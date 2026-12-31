import Cocoa

@main struct Playback {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let pet = Pet()
    app.delegate = pet
    pet.applicationDidFinishLaunching(
      Notification(name: NSApplication.didFinishLaunchingNotification))
    precondition(pet.panel.isVisible && !pet.panel.isOpaque)
    precondition(track.count == counts[.flight])

    for m in Move.allCases {
      pet.play(m)
      for i in 0..<counts[m]! {
        pet.start = pet.now - (Double(i) + 0.1) / 25
        pet.until = pet.now + 1
        pet.tick()
        precondition(pet.sprite.image!.width == 264 && pet.lastFrame == i)
        if m == .flight { precondition(pet.panel.screen!.frame.contains(pet.panel.frame)) }
      }
      print(m.rawValue, counts[m]!)
    }
    pet.interrupt()
    pet.quiet = pet.now - 121
    pet.start = pet.now - 1
    pet.tick()
    precondition(pet.action == .sleep)
    pet.signal = Signal(move: .magic)
    pet.start = pet.now - 6
    pet.tick()
    precondition(pet.action == .sleep && pet.until > pet.now)
    pet.until = pet.now - 0.1
    pet.start = pet.now - 10.5
    pet.tick()
    precondition(pet.action == .magic)
    pet.sprite.updateLayer()
    precondition(pet.sprite.layer?.contents != nil)
    print("Panel and transitions passed", pet.panel.frame, pet.menu().items.count)
    pet.play(.flight)
    pet.direction = -1
    pet.sprite.updateLayer()
    precondition(pet.sprite.layer!.frame.origin.x == 0)
    let first = UUID()
    let second = UUID()
    var test = Router()
    func event(_ id: UUID, _ move: Move, _ t: Double) -> Signal {
      test.update(Notice(session: id, state: move.rawValue, event: "test"), at: t)
    }
    precondition(event(first, .magic, 1).move == .magic)
    precondition(event(second, .waiting, 2).move == .waiting)
    precondition(event(first, .think, 3).thread == second)
    precondition(event(second, .idle, 4).thread == first)
    precondition(event(first, .idle, 5).move == .idle)
    pet.signal = Signal(move: .idle)
    pet.interrupt()
    let quietStart = pet.quiet
    pet.behavior.reset(at: pet.now - 40)
    pet.tick()
    precondition(pet.spontaneous && [.wave, .think, .flight].contains(pet.action))
    precondition(pet.quiet == quietStart)
    pet.startedIdle = true
    pet.until = pet.now + 10
    pet.begin(.flight)
    pet.start = pet.now - 5
    pet.signal = Signal(move: .waiting)
    for _ in 0..<120 { pet.tick() }
    precondition(pet.action == .waiting && pet.panel.frame.origin == pet.home)
    pet.signal = Signal(move: .magic, thread: first)
    pet.interrupt()
    pet.start = pet.now - 2
    pet.tick()
    precondition(pet.action == .magic)
    pet.signal = Signal(move: .think, thread: first)
    pet.start = pet.now - 1
    pet.tick()
    precondition(pet.action == .magic)
    pet.start = pet.now - 4.41
    pet.tick()
    precondition(pet.action == .think)
    let done = Signal(move: .idle, thread: first, completed: true)
    pet.behavior.observe(pet.signal, done, at: pet.now)
    pet.signal = done
    pet.tick()
    precondition(pet.action == .jump)
    pet.interrupt()
    for step in 0..<16 {
      let a = Double(step) * Double.pi / 8
      precondition(
        pet.respond(
          to: NSPoint(x: pet.size * (0.5 + sin(a) * 0.28), y: pet.size * (0.71 + cos(a) * 0.28))))
      precondition(pet.gazeIndex == step)
    }
    precondition(pet.respond(to: NSPoint(x: pet.size * 0.5, y: pet.size * 0.8)))
    precondition(pet.gazeIndex == -1)
    print("Autonomous gestures, landing, priority, celebration and gaze passed")

  }
}
