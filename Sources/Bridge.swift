import Foundation

struct Hook: Codable {
  let hook_event_name: String
  let session_id: UUID
  var tool_name: String?
  var state: String? {
    switch hook_event_name {
    case "UserPromptSubmit": return "think"
    case "PermissionRequest": return "waiting"
    case "PreToolUse":
      return ["request_user_input", "request_user_input_async"].contains(tool_name ?? "")
        ? "waiting" : "magic"
    case "PostToolUse": return "think"
    case "Stop", "Interrupt", "SessionEnd": return "idle"
    default: return nil
    }
  }
}
#if BRIDGE_TEST
  let portName = "org.anima.desktop.test" as CFString
#else
  let portName = "org.anima.desktop.events" as CFString
#endif
struct Notice: Codable {
  let session: UUID
  let state: String
  let event: String
}
final class Bridge {
  private var port: CFMessagePort?
  let handler: (Notice) -> Void
  init(_ handler: @escaping (Notice) -> Void) {
    self.handler = handler
    var context = CFMessagePortContext(
      version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil,
      copyDescription: nil)
    let callback: CFMessagePortCallBack = { _, _, bytes, info in
      guard let info, let bytes, CFDataGetLength(bytes) < 512,
        let notice = try? JSONDecoder().decode(Notice.self, from: bytes as Data)
      else { return nil }
      Unmanaged<Bridge>.fromOpaque(info).takeUnretainedValue().handler(notice)
      return nil
    }
    port = CFMessagePortCreateLocal(nil, portName, callback, &context, nil)
    if let port { CFMessagePortSetDispatchQueue(port, .main) }
  }
  deinit { if let port { CFMessagePortInvalidate(port) } }
}
