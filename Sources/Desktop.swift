import Cocoa
import ImageIO

let prefs = UserDefaults.standard
let assets = Bundle.main.resourceURL!
let track = try! JSONDecoder().decode(
  [Int].self, from: Data(contentsOf: assets.appendingPathComponent("path.json")))
let counts = Dictionary(
  uniqueKeysWithValues: Move.allCases.map { m in
    (
      m,
      try! FileManager.default.contentsOfDirectory(
        atPath: assets.appendingPathComponent(m.rawValue).path
      ).filter { $0.hasSuffix(".png") }.count
    )
  })
final class Sprite: NSView {
  weak var pet: Pet?
  var image: CGImage? { didSet { needsDisplay = true } }
  private var down = NSPoint.zero, initial = NSPoint.zero
  private var moved = false
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override var wantsUpdateLayer: Bool { true }
  override func updateLayer() {
    layer?.contents = image
    let mirror = pet?.action == .flight && pet?.direction == -1
    layer?.setAffineTransform(
      mirror ? CGAffineTransform(translationX: bounds.width, y: 0).scaledBy(x: -1, y: 1) : .identity
    )
  }
  override func mouseDown(with event: NSEvent) {
    down = NSEvent.mouseLocation
    initial = window!.frame.origin
    moved = false
    pet?.interrupt()
  }
  override func mouseDragged(with event: NSEvent) {
    let p = NSEvent.mouseLocation
    if hypot(p.x - down.x, p.y - down.y) > 3 { moved = true }
    if moved {
      window?.setFrameOrigin(NSPoint(x: initial.x + p.x - down.x, y: initial.y + p.y - down.y))
    }
  }
  override func mouseUp(with event: NSEvent) {
    if moved {
      pet?.place(window!.frame.origin)
    } else {
      pet?.play(event.clickCount >= 2 ? .jump : .wave)
    }
  }
  override func rightMouseDown(with event: NSEvent) {
    guard let pet else { return }
    NSMenu.popUpContextMenu(pet.menu(), with: event, for: self)
  }
}
final class Pet: NSObject, NSApplicationDelegate {
  let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let sprite = Sprite()
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  let activity = Activity()
  let queue = DispatchQueue(label: "Anima.activity", qos: .utility)
  let cache = NSCache<NSString, CGImage>()
  var signal = Signal(move: .idle, connected: false)
  var behavior = Behavior()
  var spontaneous = false
  var startedIdle = false
  var lively: Bool { prefs.bool(forKey: "lively") }
  var gazeIndex: Int?
  var lastPointer = NSPoint.zero
  var lastMotion = 0.0
  lazy var gazeSheet = CGImageSourceCreateImageAtIndex(
    CGImageSourceCreateWithURL(assets.appendingPathComponent("gaze.png") as CFURL, nil)!, 0, nil)!
  var reading = false
  var pending = false
  var watch: SessionWatch?
  var router = Router()
  var bridge: Bridge?
  var lastHook: Date?
  var lastThread: UUID?
  var desktopAsleep = false
  var connection: String {
    if !linked { return label("Paused", "已暂停联动") }
    if desktopAsleep { return label("Client closed", "客户端已退出") }
    if signal.native { return "Codex Hook" }
    if !signal.connected { return label("Waiting for Codex", "等待 Codex") }
    return watch?.active == true ? label("Session events", "会话事件") : label("Polling", "定时同步")
  }
  func configure() {
    behavior.reset(at: now)
    watch = nil
    bridge = nil
    router = Router()
    lastHook = nil
    signal = Signal(move: .idle, connected: false)
    lastThread = nil
    quiet = now
    item.button?.toolTip = "Anima"
    guard linked else { return }
    bridge = Bridge { [weak self] event in
      guard let self, self.linked else { return }
      self.lastHook = Date()
      self.desktopAsleep = false
      let routed = self.router.update(event, at: self.now)
      self.receive(routed)
    }
    watch = SessionWatch(root: activity.root) { [weak self] in
      self?.poll()
    }
    poll()
  }
  @objc func desktopEvent(_ note: Notification) {
    guard linked,
      let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
      app.bundleIdentifier == "com.openai.codex"
    else { return }
    desktopAsleep = note.name == NSWorkspace.didTerminateApplicationNotification
    if desktopAsleep {
      router = Router()
      signal = Signal(move: .idle)
      quiet = now - 121
    } else {
      quiet = now
      poll()
      if panel.isVisible { play(.wave) }
    }
  }
  func receive(_ next: Signal) {
    guard linked && !desktopAsleep else { return }
    if signal.move != next.move { quiet = now }
    behavior.observe(signal, next, at: now)
    signal = next
    if let id = next.thread { lastThread = id }
    item.button?.toolTip = "Anima · " + connection + " · " + next.move.title
  }
  var home = NSPoint.zero
  var action = Move.wave
  var start = ProcessInfo.processInfo.systemUptime
  var until: Double = 0
  var quiet = ProcessInfo.processInfo.systemUptime
  var lastFrame = -1
  var direction: CGFloat = 1
  var range: CGFloat = 0
  var size: CGFloat { prefs.double(forKey: "size") }
  var linked: Bool { prefs.bool(forKey: "linked") }
  var now: Double { ProcessInfo.processInfo.systemUptime }
  func applicationDidFinishLaunching(_ n: Notification) {
    prefs.register(defaults: [
      "size": 190.0, "linked": true, "sleep": true, "lively": true, "wander": true, "gaze": true,
    ])
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.isReleasedWhenClosed = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    sprite.wantsLayer = true
    panel.contentView = sprite
    sprite.pet = self
    panel.setContentSize(NSSize(width: size, height: size))
    cache.totalCostLimit = 68 * 1024 * 1024
    item.button?.image = NSImage(
      systemSymbolName: "moon.stars.fill", accessibilityDescription: "Anima")
    item.button?.target = self
    item.button?.action = #selector(showMenu)
    if let point = prefs.string(forKey: "point") {
      place(NSPointFromString(point))
    } else {
      reset()
    }
    panel.orderFrontRegardless()
    play(.wave)
    Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] _ in self?.tick() }
    configure()
    // Reconcile delayed database updates and expired sessions.
    Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.poll() }
    for event in [
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
    ] {
      NSWorkspace.shared.notificationCenter.addObserver(
        self, selector: #selector(desktopEvent(_:)), name: event, object: nil)
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(reposition),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
  }
  func reset() {
    let f = NSScreen.main!.visibleFrame
    place(.init(x: f.maxX - size - 24, y: f.minY + 12))
  }
  @objc func reposition() { place(home) }
  func place(_ point: NSPoint) {
    let mid = NSPoint(x: point.x + size / 2, y: point.y + size / 2)
    let f = (NSScreen.screens.first { $0.frame.contains(mid) } ?? NSScreen.main!).visibleFrame
    home = NSPoint(
      x: min(max(point.x, f.minX), f.maxX - size), y: min(max(point.y, f.minY), f.maxY - size))
    panel.setFrameOrigin(home)
    prefs.set(NSStringFromPoint(home), forKey: "point")
    quiet = now
  }
  func poll() {
    guard linked && !desktopAsleep else { return }
    if reading {
      pending = true
      return
    }
    reading = true
    queue.async { [weak self] in
      guard let self else { return }
      let next = self.activity.poll()
      let files = self.activity.files
      DispatchQueue.main.async {
        self.reading = false
        self.watch?.follow(files)
        let routed = self.router.update(next, at: self.now)
        self.receive(routed)
        if self.pending {
          self.pending = false
          self.poll()
        }
      }
    }
  }
  func interrupt() {
    if action == .flight { home = panel.frame.origin }
    behavior.reset(at: now)
    spontaneous = false
    until = 0
    quiet = now
    begin(.idle)
  }
  func play(_ m: Move) {
    panel.orderFrontRegardless()
    behavior.reset(at: now)
    spontaneous = false
    quiet = now
    until = now + Double(counts[m]!) / 25
    begin(m)
  }
  func begin(_ m: Move) {
    gazeIndex = nil
    action = m
    start = now
    lastFrame = -1
    panel.setFrameOrigin(home)
    if m == .flight {
      let f = panel.screen!.visibleFrame
      let left = home.x - f.minX
      let right = f.maxX - size - home.x
      direction = right >= left ? 1 : -1
      range = min(size / 264, max(left, right) / 478)
    }
    tick()
  }
  func lookAtPointer() -> Bool {
    guard prefs.bool(forKey: "gaze"), action == .idle, until == 0, signal.move == .idle else {
      return false
    }
    return respond(to: panel.mouseLocationOutsideOfEventStream)
  }
  func respond(to p: NSPoint) -> Bool {
    if p != lastPointer {
      lastPointer = p
      lastMotion = now
    }
    guard sprite.bounds.contains(p), now - lastMotion < 1.5 else { return false }
    let x = (p.x - size * 0.5) * 264 / size
    let y = (p.y - size * 0.71) * 264 / size
    if abs(x) < 29 && y > 6 && y < 41 {
      if gazeIndex != -1 {
        gazeIndex = -1
        lastFrame = -1
        show(.idle, 37)
      }
      return true
    }
    guard let angle = Behavior.gaze(x: x, y: y) else { return false }
    if angle != gazeIndex {
      gazeIndex = angle
      lastFrame = -1
      let cell = gazeSheet.cropping(
        to: CGRect(x: angle % 8 * 192, y: angle / 8 * 208, width: 192, height: 208))!
      let context = CGContext(
        data: nil, width: 264, height: 264, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      context.draw(cell, in: CGRect(x: 31, y: 25, width: 202, height: 219))
      sprite.image = context.makeImage()
    }
    return true
  }
  func tick() {
    guard panel.isVisible else { return }
    let elapsed = now - start
    let frame = Int(elapsed * 25)
    if spontaneous
      && (!lively || signal.move == .waiting || signal.move == .error
        || startedIdle != (signal.move == .idle)
        || (action == .flight && !prefs.bool(forKey: "wander")))
    {
      if action == .flight && frame < 260 {
        // Finish the existing route instead of teleporting to the perch.
        start -= 0.06
        until = start + Double(counts[action]!) / 25
      } else {
        until = 0
      }
    }
    if now >= until {
      let finished = until > 0
      spontaneous = false
      let resting = prefs.bool(forKey: "sleep") && now - quiet > 120
      let boundary = frame >= counts[action]! && frame % counts[action]! <= lastFrame
      if lively && !desktopAsleep && !(resting && signal.move == .idle) && action != .sleep
        && (signal.move == .idle || boundary),
        let move = behavior.due(
          at: now, state: signal.move, current: action, canFly: prefs.bool(forKey: "wander"))
      {
        spontaneous = true
        startedIdle = signal.move == .idle
        until = now + Double(counts[move]!) / 25
        begin(move)
        if move == .flight {
          start -= 3.15
          until -= 3.15
        }
        return
      }
      let wanted: Move =
        signal.move != .idle
        ? signal.move : (prefs.bool(forKey: "sleep") && now - quiet > 120 ? .sleep : .idle)
      let holdGesture =
        action.working && wanted.working && wanted != .review && !finished && !boundary
      let urgent = wanted == .waiting || wanted == .error
      if wanted != action && !holdGesture && (frame >= 12 || finished || urgent) {
        if action == .sleep && until == 0 && frame >= 90 {
          start = now - 165.0 / 25
          until = start + Double(counts[.sleep]!) / 25
          return
        }
        until = 0
        begin(wanted)
        return
      }
      if until > 0 { until = 0 }
    }
    if lookAtPointer() { return }
    gazeIndex = nil
    var i = frame % counts[action]!
    if action == .sleep && until == 0 && frame >= 90 { i = 90 + (frame - 90) % 78 }
    if i == lastFrame { return }
    lastFrame = i
    if action == .flight {
      panel.setFrameOrigin(NSPoint(x: home.x + direction * range * CGFloat(track[i]), y: home.y))
    }
    show(action, i)
  }
  func show(_ action: Move, _ i: Int) {
    let key = "\(action.rawValue)/\(i).png" as NSString
    let image: CGImage
    if let hit = cache.object(forKey: key) {
      image = hit
    } else {
      let src = CGImageSourceCreateWithURL(
        assets.appendingPathComponent(key as String) as CFURL, nil)!
      image = CGImageSourceCreateImageAtIndex(
        src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)!
      cache.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
    }
    sprite.image = image
  }
  @objc func showMenu() {
    let button = item.button!
    menu().popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
  }
  func menu() -> NSMenu {
    let m = NSMenu()
    func add(_ title: String, _ id: String, _ checked: Bool = false, _ target: NSMenu? = nil) {
      let row = NSMenuItem(title: title, action: #selector(command(_:)), keyEquivalent: "")
      row.target = self
      row.representedObject = id
      row.state = checked ? .on : .off
      (target ?? m).addItem(row)
    }
    m.addItem(withTitle: "Anima  ·  " + action.title, action: nil, keyEquivalent: "")
    m.addItem(withTitle: connection + " · " + signal.move.title, action: nil, keyEquivalent: "")
    if linked, let date = lastHook {
      m.addItem(
        withTitle: label("Last hook · ", "最近 Hook · ")
          + date.formatted(date: .omitted, time: .standard), action: nil,
        keyEquivalent: "")
    }
    if linked && lastThread != nil { add(label("Open linked thread", "打开关联会话"), "thread") }
    add(panel.isVisible ? label("Hide Anima", "隐藏桌宠") : label("Show Anima", "显示桌宠"), "visible")
    add(
      linked && !signal.connected
        ? label("Follow Codex (waiting)", "跟随 Codex（等待连接）") : label("Follow Codex", "跟随 Codex"),
      "linked", linked)
    add(label("Ambient actions and celebrations", "自主动作与完成庆祝"), "lively", lively)
    if lively { add(label("Fly when idle", "空闲时飞一圈"), "wander", prefs.bool(forKey: "wander")) }
    add(label("Follow pointer and head pats", "鼠标跟随与摸头"), "gaze", prefs.bool(forKey: "gaze"))
    add(label("Sleep after two minutes", "空闲两分钟后入睡"), "sleepToggle", prefs.bool(forKey: "sleep"))
    m.addItem(.separator())
    let moves = NSMenu()
    m.addItem(withTitle: label("Play animation", "播放动作"), action: nil, keyEquivalent: "").submenu =
      moves
    for a in Move.allCases { add(a.title, a.rawValue, action == a, moves) }
    let sizes = NSMenu()
    m.addItem(withTitle: label("Size", "大小"), action: nil, keyEquivalent: "").submenu = sizes
    for n in [128, 160, 190, 224, 264] { add("\(n) pt", String(n), size == CGFloat(n), sizes) }
    add(label("Reset position", "回到屏幕右下角"), "reset")
    m.addItem(.separator())
    add(label("Quit Anima", "退出 Anima"), "quit")
    return m
  }
  @objc func command(_ sender: NSMenuItem) {
    let key = sender.representedObject as! String
    switch key {
    case "thread":
      if let id = lastThread {
        NSWorkspace.shared.open(URL(string: "codex://threads/" + id.uuidString.lowercased())!)
      }
    case "visible": if panel.isVisible { panel.orderOut(nil) } else { play(.wave) }
    case "linked":
      prefs.set(!linked, forKey: "linked")
      desktopAsleep = false
      configure()
    case "lively", "wander", "gaze":
      prefs.set(!prefs.bool(forKey: key), forKey: key)
      behavior.reset(at: now)
    case "sleepToggle":
      prefs.set(!prefs.bool(forKey: "sleep"), forKey: "sleep")
      quiet = now
    case "reset":
      reset()
      play(.wave)
    case "quit": NSApp.terminate(nil)
    default:
      if let m = Move(rawValue: key) {
        play(m)
      } else if let n = Double(key) {
        let delta = (size - n) / 2
        prefs.set(n, forKey: "size")
        panel.setContentSize(NSSize(width: n, height: n))
        place(NSPoint(x: home.x + delta, y: home.y))
        play(.idle)
      }
    }
  }
}
