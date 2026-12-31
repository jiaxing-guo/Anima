import Foundation

@main enum Helper {
  static func main() {
    let input = FileHandle.standardInput.readDataToEndOfFile()
    guard let port = CFMessagePortCreateRemote(nil, portName),
      let hook = try? JSONDecoder().decode(Hook.self, from: input),
      let state = hook.state,
      let payload = try? JSONEncoder().encode(
        Notice(session: hook.session_id, state: state, event: hook.hook_event_name))
    else { return }
    CFMessagePortSendRequest(port, 1, payload as CFData, 0.05, 0, nil, nil)
  }
}
