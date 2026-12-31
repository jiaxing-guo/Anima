import Foundation
import SQLite3

@main struct Tests {
  static func main() throws {
    let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let sessions = temp.appendingPathComponent("sessions")
    try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    let watch = Activity(root: temp)
    precondition(!watch.poll().connected)
    let file = sessions.appendingPathComponent("test.jsonl")
    var db: OpaquePointer?
    sqlite3_open(temp.appendingPathComponent("state_5.sqlite").path, &db)
    precondition(
      sqlite3_exec(
        db,
        "CREATE TABLE threads(rollout_path,archived,updated_at,id); INSERT INTO threads VALUES ('\(file.path)',0,unixepoch(),'\(UUID().uuidString)');",
        nil, nil, nil) == 0)
    sqlite3_close(db)
    var text = ""
    for (kind, name, expected) in [
      ("task_started", "", Move.think), ("custom_tool_call", "exec", .magic),
      ("function_call", "request_user_input_async", .waiting), ("function_call_output", "", .magic),
      ("entered_review_mode", "", .review), ("error", "", .error), ("task_complete", "", .idle),
    ] {
      let outer = kind.contains("call") ? "response_item" : "event_msg"
      text += #"{"type":"\#(outer)","payload":{"type":"\#(kind)","name":"\#(name)"}}"# + "\n"
      try text.write(to: file, atomically: true, encoding: .utf8)
      precondition(watch.poll().move == expected)
      precondition(watch.poll().move == expected)
    }
    precondition(watch.poll().thread != nil)
    let id = UUID()
    let job = Signal(move: .magic, thread: id)
    let stop = Signal(move: .idle, thread: id, completed: true)
    var b = Behavior()
    b.reset(at: 0)
    precondition(b.due(at: 12, state: .idle, current: .idle, canFly: true) == nil)
    let bag = [29.0, 66, 103].compactMap {
      b.due(at: $0, state: .idle, current: .idle, canFly: true)
    }
    precondition(Set(bag) == Set([.wave, .think, .flight]))
    b.observe(job, stop, at: 110)
    precondition(b.due(at: 111, state: .idle, current: .magic, canFly: true) == .jump)
    precondition(b.due(at: 112, state: .idle, current: .jump, canFly: true) == nil)
    b.observe(job, stop, at: 117)
    precondition(b.due(at: 118, state: .idle, current: .magic, canFly: true) == nil)
    b.reset(at: 130)
    precondition(b.due(at: 158, state: .waiting, current: .magic, canFly: true) == nil)
    precondition(b.due(at: 158, state: .magic, current: .magic, canFly: true) == .review)
    precondition(b.due(at: 194, state: .think, current: .think, canFly: true) == .magic)
    precondition(
      Behavior.gaze(x: 0, y: 60) == 0 && Behavior.gaze(x: 60, y: 0) == 4
        && Behavior.gaze(x: 0, y: -60) == 8 && Behavior.gaze(x: -60, y: 0) == 12)
    var router = Router()
    precondition(
      !router.update(Notice(session: id, state: "idle", event: "Interrupt"), at: 0).completed)
    precondition(router.update(Notice(session: id, state: "idle", event: "Stop"), at: 1).completed)
    print("Activity and behavior passed")
  }
}
