#if os(macOS)
  import AppKit

  /// The paged reader's scroll view: in horizontal page modes a two-finger trackpad swipe
  /// turns exactly one page (or spread) instead of free-scrolling the strip of pages.
  /// Mouse wheels and vertical modes keep the native scrolling.
  final class PagedSwipeScrollView: NSScrollView {
    /// Finger travel of a completed swipe: negative = leftward.
    var onSwipe: ((CGFloat) -> Void)?
    var turnsPagesOnSwipe = false

    private var tracker = TrackpadSwipeTracker()

    override func scrollWheel(with event: NSEvent) {
      guard turnsPagesOnSwipe, TrackpadSwipeTracker.isTrackpadGesture(event) else {
        super.scrollWheel(with: event)
        return
      }
      if let travel = tracker.consume(event) {
        onSwipe?(travel)
      }
    }
  }
#endif
