import Foundation

extension Move {
  var working: Bool { self == .magic || self == .think || self == .review }
}

struct Behavior {
  private var nextIdle = 0.0
  private var nextWork = 0.0
  private var lastJump = -Double.infinity
  private var celebrateUntil = 0.0
  private var idleBag = [Move]()
  private var lastIdle: Move?
  private var inspectNext = true

  mutating func reset(at time: Double) {
    nextIdle = time + Double.random(in: 18...28)
    nextWork = time + Double.random(in: 18...26)
    celebrateUntil = 0
  }

  mutating func observe(_ old: Signal, _ new: Signal, at time: Double) {
    if old.move.working && new.completed && new.move == .idle && new.thread == old.thread
      && time - lastJump >= 18
    {
      reset(at: time)
      celebrateUntil = time + 3.8
    } else if old.move != new.move && !(old.move.working && new.move.working) {
      reset(at: time)
    }
  }

  mutating func due(at time: Double, state: Move, current: Move, canFly: Bool) -> Move? {
    if state == .idle {
      if time < celebrateUntil {
        lastJump = time
        celebrateUntil = 0
        return .jump
      }
      guard time >= nextIdle && current == .idle else { return nil }
      if !canFly { idleBag.removeAll { $0 == .flight } }
      if idleBag.isEmpty {
        idleBag = (canFly ? [Move.flight, .wave, .think] : [.wave, .think]).shuffled()
        if idleBag.last == lastIdle { idleBag.swapAt(0, idleBag.count - 1) }
      }
      let move = idleBag.removeLast()
      lastIdle = move
      nextIdle = time + Double.random(in: 28...36)
      return move
    }
    guard state == .magic || state == .think, time >= nextWork, current.working else { return nil }
    nextWork = time + Double.random(in: 22...34)
    defer { inspectNext.toggle() }
    if inspectNext && current != .review { return .review }
    return current == .think ? .magic : .think
  }

  static func gaze(x: Double, y: Double) -> Int? {
    guard hypot(x, y) > 12 else { return nil }
    return (Int((atan2(x, y) * 8 / .pi).rounded()) + 16) % 16
  }
}
