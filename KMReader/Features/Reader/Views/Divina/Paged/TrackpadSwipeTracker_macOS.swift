#if os(macOS)
  import AppKit

  /// Turns one two-finger trackpad swipe into at most one page step.
  /// Mouse wheels carry no gesture phase and are left to the caller.
  struct TrackpadSwipeTracker {
    static let threshold: CGFloat = 40

    private var accumulated: CGFloat = 0
    private var didFire = false
    private var inGesture = false

    static func isTrackpadGesture(_ event: NSEvent) -> Bool {
      !event.phase.isEmpty || !event.momentumPhase.isEmpty
    }

    /// Physical finger movement, independent of natural scrolling: negative x = leftward.
    static func fingerDelta(_ event: NSEvent) -> CGSize {
      // AppKit's uninverted convention is +1 = swipe left; natural scrolling already
      // inverts the delta to follow the finger, so only uninverted deltas flip.
      let sign: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
      return CGSize(width: sign * event.scrollingDeltaX, height: sign * event.scrollingDeltaY)
    }

    /// The finger travel once it passes the threshold, once per gesture; nil otherwise.
    /// A gesture may arrive without its `began` event when a zoomed page hands it over midway.
    mutating func consume(_ event: NSEvent) -> CGFloat? {
      if event.phase.contains(.began) || event.phase.contains(.mayBegin) {
        reset()
        inGesture = true
      }
      if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
        reset()
        return nil
      }
      guard event.phase.contains(.changed) else { return nil }
      if !inGesture {
        reset()
        inGesture = true
      }
      guard !didFire else { return nil }

      let delta = Self.fingerDelta(event)
      guard abs(delta.width) > abs(delta.height) else { return nil }
      accumulated += delta.width
      guard abs(accumulated) >= Self.threshold else { return nil }
      didFire = true
      return accumulated
    }

    private mutating func reset() {
      accumulated = 0
      didFire = false
      inGesture = false
    }
  }
#endif
