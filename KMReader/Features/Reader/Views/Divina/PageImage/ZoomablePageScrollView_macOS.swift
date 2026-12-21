#if os(macOS)
  import AppKit

  /// One page's zoom view. It keeps trackpad swipes only while zoomed, to pan; a swipe on an
  /// unzoomed page, or one that pushes past the edge the zoomed page already rests on, goes
  /// to the paged scroll view around it, which turns the page.
  final class ZoomablePageScrollView: NSScrollView {
    private enum Route {
      case undecided
      case pan
      case pageTurn
    }

    private var route: Route = .pan
    private var restsOnLeadingEdge = false
    private var restsOnTrailingEdge = false

    private var isZoomed: Bool {
      magnification > minMagnification + 0.01
    }

    override func scrollWheel(with event: NSEvent) {
      guard TrackpadSwipeTracker.isTrackpadGesture(event) else {
        super.scrollWheel(with: event)
        return
      }
      if event.phase.contains(.began) || event.phase.contains(.mayBegin) {
        startGesture()
      }
      if route == .undecided, event.phase.contains(.changed) {
        decideRoute(for: TrackpadSwipeTracker.fingerDelta(event))
      }

      switch route {
      case .pageTurn:
        superview?.enclosingScrollView?.scrollWheel(with: event)
      case .pan, .undecided:
        super.scrollWheel(with: event)
      }
    }

    private func startGesture() {
      guard isZoomed, let documentView else {
        route = .pageTurn
        return
      }
      let visible = contentView.bounds
      let content = documentView.frame
      restsOnLeadingEdge = visible.minX <= content.minX + 1
      restsOnTrailingEdge = visible.maxX >= content.maxX - 1
      route = .undecided
    }

    private func decideRoute(for delta: CGSize) {
      guard delta != .zero else { return }
      guard abs(delta.width) > abs(delta.height) else {
        route = .pan
        return
      }
      // Fingers moving right reveal the left side, so they push past the leading edge.
      let pushesPastEdge = delta.width > 0 ? restsOnLeadingEdge : restsOnTrailingEdge
      route = pushesPastEdge ? .pageTurn : .pan
    }
  }
#endif
