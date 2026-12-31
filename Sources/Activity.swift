import Foundation
import SQLite3

private let chinese = Locale.preferredLanguages.first?.hasPrefix("zh") == true
func label(_ english: String, _ translated: String) -> String { chinese ? translated : english }

enum Move: String, CaseIterable {
  case idle, wave, jump, flight, think, magic, waiting, review, error, sleep
  var title: String {
    switch self {
    case .idle: return label("Idle", "安静陪伴")
    case .wave: return label("Wave", "挥手问候")
    case .jump: return label("Jump", "提裙跳跃")
    case .flight: return label("Fly", "飞一圈")
    case .think: return label("Think", "思考")
    case .magic: return label("Cast a spell", "魔法编程")
    case .waiting: return label("Wait for input", "等待回复")
    case .review: return label("Review", "审查代码")
    case .error: return label("Error", "报错炸毛")
    case .sleep: return label("Sleep", "抱尾入睡")
    }
  }
}

struct Record: Decodable {
  struct Payload: Decodable {
    let type: String?
    let name: String?
    let phase: String?
  }
  let type: String
  let payload: Payload
  var move: Move? {
    switch (type, payload.type) {
    case ("event_msg", "task_complete"), ("event_msg", "turn_aborted"): return .idle
    case ("event_msg", "error"), ("event_msg", "task_failed"): return .error
    case ("event_msg", "task_started"), ("response_item", "reasoning"): return .think
    case ("event_msg", "entered_review_mode"): return .review
    case ("event_msg", "exited_review_mode"): return .magic
    case ("event_msg", "request_user_input"), ("event_msg", "exec_approval_request"),
      ("event_msg", "apply_patch_approval_request"):
      return .waiting
    case ("response_item", "message") where payload.phase == "final_answer": return .idle
    case ("response_item", "function_call"), ("response_item", "custom_tool_call"):
      return ["request_user_input", "request_user_input_async"].contains(payload.name ?? "")
        ? .waiting : .magic
    case ("response_item", "function_call_output"), ("response_item", "custom_tool_call_output"):
      return .magic
    default: return nil
    }
  }
}

struct Signal: Equatable {
  var move: Move
  var connected: Bool = true
  var thread: UUID?
  var native = false
  var completed = false
}

final class Activity {
  let root: URL
  private(set) var files = Set<String>()
  private var cache = [String: (bytes: UInt64, move: Move)]()
  private let decoder = JSONDecoder()
  init(root: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex"))
  { self.root = root }

  func poll() -> Signal {
    var db: OpaquePointer?
    defer { sqlite3_close(db) }
    let unavailable = Signal(move: .idle, connected: false)
    guard
      sqlite3_open_v2(
        root.appendingPathComponent("state_5.sqlite").path, &db, SQLITE_OPEN_READONLY, nil)
        == SQLITE_OK
    else { return unavailable }
    var q: OpaquePointer?
    defer { sqlite3_finalize(q) }
    let sql =
      "SELECT rollout_path,id FROM threads WHERE archived=0 AND updated_at>unixepoch()-900 ORDER BY updated_at DESC, rowid DESC LIMIT 12"
    guard sqlite3_prepare_v2(db, sql, -1, &q, nil) == SQLITE_OK else { return unavailable }
    var paths = [String]()
    var ids = [String: UUID]()
    while sqlite3_step(q) == SQLITE_ROW {
      if let p = sqlite3_column_text(q, 0), let id = sqlite3_column_text(q, 1) {
        let path = String(cString: p)
        paths.append(path)
        ids[path] = UUID(uuidString: String(cString: id))
      }
    }
    files.removeAll()
    cache = cache.filter { paths.contains($0.key) }
    var current = Signal(move: .idle, thread: paths.first.flatMap { ids[$0] })
    for path in paths {
      let url = URL(fileURLWithPath: path).resolvingSymlinksInPath()
      guard
        url.path.hasPrefix(
          root.appendingPathComponent("sessions").resolvingSymlinksInPath().path + "/"),
        url.pathExtension == "jsonl",
        let file = try? FileHandle(forReadingFrom: url)
      else { continue }
      defer { try? file.close() }
      files.insert(url.path)
      do {
        let size = try file.seekToEnd()
        let previous = cache[path]
        if previous?.bytes != size {
          let start = size > 262144 ? size - 262144 : 0
          try file.seek(toOffset: start)
          let data = try file.read(upToCount: Int(size - start)) ?? Data()
          var state = previous?.move ?? .idle
          for line in data.split(separator: 10).reversed() where line.count < 65536 {
            if let event = try? decoder.decode(Record.self, from: line), let move = event.move {
              if event.payload.type == "task_complete" && state.working && current.move == .idle {
                current = Signal(move: .idle, thread: ids[path], completed: true)
              }
              state = move
              break
            }
          }
          cache[path] = (size, state)
        }
        if let move = cache[path]?.move, move != .idle {
          if current.move == .idle { current = Signal(move: move, thread: ids[path]) }
          if move == .waiting && current.move != .waiting {
            current = Signal(move: move, thread: ids[path])
          }
        }
      } catch { continue }
    }
    return current
  }
}

struct Router {
  private var active = [UUID: (Move, Double)]()
  private var log = Signal(move: .idle, connected: false)
  mutating func update(_ event: Notice, at now: Double) -> Signal {
    if let m = Move(rawValue: event.state) { active[event.session] = (m, now) }
    var result = current(now)
    if event.event == "Stop" && result.move == .idle {
      result = Signal(move: .idle, thread: event.session, native: true, completed: true)
    }
    return result
  }
  mutating func update(_ next: Signal, at now: Double) -> Signal {
    log = next
    if let id = next.thread, let (move, since) = active[id], now - since > 1.5,
      next.move == .error || next.move == .review || next.move == .idle && move != .waiting
    {
      active[id] = nil
    }
    return current(now)
  }
  private mutating func current(_ now: Double) -> Signal {
    active = active.filter { now - $0.value.1 < ($0.value.0 == .idle ? 3 : 900) }
    let running = active.filter { $0.value.0 != .idle }
    let priority = running.filter { $0.value.0 == .waiting }
    if let chosen = (priority.isEmpty ? running : priority).max(by: { $0.value.1 < $1.value.1 }) {
      if log.move == .waiting && !active.keys.contains(log.thread ?? chosen.key) { return log }
      return Signal(move: chosen.value.0, thread: chosen.key, native: true)
    }
    if let id = log.thread, active[id] != nil {
      return Signal(move: .idle, thread: id, native: true)
    }
    return log
  }
}
