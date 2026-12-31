import CoreServices
import Foundation

// FSEvents delivers session writes even when a new dated directory is created.
final class SessionWatch {
  private var stream: FSEventStreamRef?
  private let onChange: () -> Void
  private var scheduled = false
  private func schedule() {
    guard !scheduled else { return }
    scheduled = true
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
      self?.scheduled = false
      self?.onChange()
    }
  }
  init(root: URL, onChange: @escaping () -> Void) {
    self.onChange = onChange
    var ctx = FSEventStreamContext(
      version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil,
      copyDescription: nil)
    let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
      guard let info else { return }
      Unmanaged<SessionWatch>.fromOpaque(info).takeUnretainedValue().schedule()
    }
    let flags = FSEventStreamCreateFlags(
      kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagNoDefer)
    guard
      let stream = FSEventStreamCreate(
        nil, callback, &ctx, [root.appendingPathComponent("sessions").path] as CFArray,
        FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.15, flags)
    else { return }
    FSEventStreamSetDispatchQueue(stream, .main)
    if FSEventStreamStart(stream) {
      self.stream = stream
    } else {
      FSEventStreamInvalidate(stream)
      FSEventStreamRelease(stream)
    }
  }
  private var sources = [String: DispatchSourceFileSystemObject]()
  func follow(_ paths: Set<String>) {
    for path in sources.keys where !paths.contains(path) {
      sources.removeValue(forKey: path)?.cancel()
    }
    for path in paths where sources[path] == nil {
      let fd = open(path, O_EVTONLY | O_CLOEXEC)
      guard fd >= 0 else { continue }
      let src = DispatchSource.makeFileSystemObjectSource(
        fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
      src.setCancelHandler { close(fd) }
      src.setEventHandler { [weak self] in self?.schedule() }
      sources[path] = src
      src.resume()
    }
  }
  var active: Bool { stream != nil }
  deinit {
    for source in sources.values { source.cancel() }
    if let stream {
      FSEventStreamStop(stream)
      FSEventStreamInvalidate(stream)
      FSEventStreamRelease(stream)
    }
  }
}
