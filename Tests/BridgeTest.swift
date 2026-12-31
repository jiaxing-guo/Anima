import Foundation

@main enum Test {
  static func main() throws {
    let session = UUID()
    var received = [String]()
    let b = Bridge { n in
      precondition(n.session == session)
      received.append(n.state)
    }
    let start = Date()
    for event in [
      "UserPromptSubmit", "PreToolUse", "PermissionRequest", "PostToolUse", "Stop", "Interrupt",
    ] {
      let p = Process()
      p.executableURL = URL(fileURLWithPath: "build/TestEvent")
      let pipe = Pipe()
      p.standardInput = pipe
      try p.run()
      let input =
        #"{"hook_event_name":"\#(event)","session_id":"\#(session)","tool_name":"Bash","prompt":"not sent"}"#
      try pipe.fileHandleForWriting.write(contentsOf: Data(input.utf8))
      try pipe.fileHandleForWriting.close()
      p.waitUntilExit()
      precondition(p.terminationStatus == 0)
    }
    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
    withExtendedLifetime(b) {}
    print(received, Date().timeIntervalSince(start))
    if received != ["think", "magic", "waiting", "think", "idle", "idle"] { exit(1) }
  }
}
