import Foundation

@main struct WatchTest {
  static func main() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let dir = root.appendingPathComponent("sessions")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    var changed = false
    let w = SessionWatch(root: root) { changed = true }
    precondition(w.active)
    let date = Date()
    try Data("event".utf8).write(to: dir.appendingPathComponent("a.jsonl"))
    while !changed && date.timeIntervalSinceNow > -3 {
      RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }
    precondition(changed)
    let path = dir.appendingPathComponent("a.jsonl").path
    w.follow([path])
    changed = false
    let f = FileHandle(forWritingAtPath: path)!
    try f.seekToEnd()
    try f.write(contentsOf: Data("append".utf8))
    while !changed && date.timeIntervalSinceNow > -4 {
      RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }
    precondition(changed)
    try f.close()
    w.follow([])
    print("File event in", -date.timeIntervalSinceNow)
  }
}
