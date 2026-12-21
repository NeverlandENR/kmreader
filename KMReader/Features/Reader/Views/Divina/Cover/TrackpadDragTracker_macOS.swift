#if os(macOS)
  import AppKit

  /// Turns a two-finger trackpad gesture into a drag, in the same terms as a mouse pan in the
  /// container's coordinates (x grows rightward, y upward), so the page can follow the fingers.
  /// Momentum events are ignored: letting go ends the drag.
  struct TrackpadDragTracker {
    enum Update {
      case changed(translation: NSPoint)
      case ended(translation: NSPoint, velocity: NSPoint)
    }

    private var translation = NSPoint.zero
    private var velocity = NSPoint.zero
    private var lastTimestamp: TimeInterval = 0
    private var isActive = false
    private var hasMoved = false

    mutating func consume(_ event: NSEvent) -> Update? {
      if event.phase.contains(.began) || event.phase.contains(.mayBegin) {
        start(at: event.timestamp)
        return nil
      }
      if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
        let update: Update? = hasMoved ? .ended(translation: translation, velocity: velocity) : nil
        isActive = false
        hasMoved = false
        return update
      }
      guard event.phase.contains(.changed) else { return nil }
      if !isActive {
        start(at: event.timestamp)
      }

      let finger = TrackpadSwipeTracker.fingerDelta(event)
      let step = NSPoint(x: finger.width, y: -finger.height)
      translation.x += step.x
      translation.y += step.y
      let elapsed = event.timestamp - lastTimestamp
      lastTimestamp = event.timestamp
      if elapsed > 0 {
        velocity.x = velocity.x * 0.5 + step.x / elapsed * 0.5
        velocity.y = velocity.y * 0.5 + step.y / elapsed * 0.5
      }
      hasMoved = true
      return .changed(translation: translation)
    }

    private mutating func start(at timestamp: TimeInterval) {
      translation = .zero
      velocity = .zero
      lastTimestamp = timestamp
      isActive = true
      hasMoved = false
    }
  }
#endif
