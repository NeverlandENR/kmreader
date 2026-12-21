#if os(macOS)
  import AppKit
  import SwiftUI

  final class NativePagedPageContentView: NSView {
    private let scrollView = ZoomablePageScrollView()
    private let contentStack = NSStackView()
    private var pageViews: [NativePageItem] = []

    private weak var viewModel: ReaderViewModel?
    private var currentItem: ReaderViewItem?
    private var currentPageData: [NativePageData] = []
    private var currentScreenSize: CGSize = .zero
    private var currentSplitWidePageMode: SplitWidePageMode = .auto
    private var renderConfig = ReaderRenderConfig(
      tapZoneMode: .defaultLayout,
      tapZoneInversionMode: .auto,
      showPageNumber: true,
      showPageShadow: true,
      readerBackground: .system,
      enableLiveText: false,
      enableImageContextMenu: false,
      supportsPageSoloActions: false,
      doubleTapZoomScale: 3.0,
      doubleTapZoomMode: .enabled
    )
    private var readingDirection: ReadingDirection = .ltr
    private var isPlaybackActive = false
    private var tracksGlobalZoomState = true
    private var isUpdatingMagnification = false
    private var sharpenTask: Task<Void, Never>?
    /// Waits for the zoom or pan to settle before sharpening, so moving stays smooth.
    private let sharpenDelay: Duration = .milliseconds(220)
    /// Off where the view sits on a deck that paints the reader background itself, so only
    /// the pages move when the deck slides.
    var drawsReaderBackground = true {
      didSet { applyBackground(NSColor(renderConfig.readerBackground.color)) }
    }

    override init(frame frameRect: NSRect) {
      super.init(frame: frameRect)
      setupUI()
    }

    required init?(coder: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
      super.layout()
      updatePages()
    }

    func configure(
      viewModel: ReaderViewModel,
      item: ReaderViewItem,
      screenSize: CGSize,
      renderConfig: ReaderRenderConfig,
      readingDirection: ReadingDirection,
      splitWidePageMode: SplitWidePageMode,
      isPlaybackActive: Bool,
      tracksGlobalZoomState: Bool
    ) {
      let itemChanged = currentItem != item

      self.viewModel = viewModel
      self.currentItem = item
      self.currentScreenSize = screenSize
      self.currentSplitWidePageMode = splitWidePageMode
      self.renderConfig = renderConfig
      self.readingDirection = readingDirection
      self.isPlaybackActive = isPlaybackActive
      self.tracksGlobalZoomState = tracksGlobalZoomState
      self.currentPageData = viewModel.nativePageData(
        for: item,
        readingDirection: readingDirection,
        splitWidePageMode: splitWidePageMode,
        isPlaybackActive: isPlaybackActive
      )

      if itemChanged {
        resetMagnification()
      }

      applyBackground(NSColor(renderConfig.readerBackground.color))
      contentStack.userInterfaceLayoutDirection =
        readingDirection == .rtl ? .rightToLeft : .leftToRight

      updatePages()
    }

    func updatePlaybackActive(_ isPlaybackActive: Bool) {
      guard self.isPlaybackActive != isPlaybackActive else { return }
      self.isPlaybackActive = isPlaybackActive
      guard let viewModel, let currentItem else { return }

      currentPageData = viewModel.nativePageData(
        for: currentItem,
        readingDirection: readingDirection,
        splitWidePageMode: currentSplitWidePageMode,
        isPlaybackActive: isPlaybackActive
      )
      updatePages()
    }

    func resetContent(backgroundColor: NSColor? = nil) {
      viewModel = nil
      currentItem = nil
      currentPageData = []
      currentScreenSize = .zero
      isPlaybackActive = false
      tracksGlobalZoomState = true
      if let backgroundColor {
        applyBackground(backgroundColor)
      }
      pageViews.forEach { $0.prepareForDismantle() }
      resetMagnification()
    }

    /// The union of the drawn pages in `view`'s coordinates; nil while none is shown.
    func displayedPagesFrame(in view: NSView) -> CGRect? {
      let frames = pageViews.compactMap { item in
        item.displayedImageFrame.map { item.convert($0, to: view) }
      }
      guard let first = frames.first else { return nil }
      return frames.dropFirst().reduce(first) { $0.union($1) }
    }

    private func applyBackground(_ color: NSColor) {
      wantsLayer = true
      layer?.backgroundColor = drawsReaderBackground ? color.cgColor : NSColor.clear.cgColor
      scrollView.backgroundColor = color
      scrollView.drawsBackground = drawsReaderBackground
    }

    private func setupUI() {
      wantsLayer = true

      scrollView.translatesAutoresizingMaskIntoConstraints = false
      scrollView.hasVerticalScroller = false
      scrollView.hasHorizontalScroller = false
      scrollView.allowsMagnification = true
      scrollView.minMagnification = 1.0
      scrollView.maxMagnification = 8.0
      applyBackground(NSColor(renderConfig.readerBackground.color))
      addSubview(scrollView)

      contentStack.orientation = .horizontal
      contentStack.distribution = .fillEqually
      contentStack.spacing = 0
      contentStack.translatesAutoresizingMaskIntoConstraints = false
      scrollView.documentView = contentStack

      NSLayoutConstraint.activate([
        scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
        scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
        scrollView.topAnchor.constraint(equalTo: topAnchor),
        scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
        contentStack.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor),
        contentStack.heightAnchor.constraint(equalTo: scrollView.contentView.heightAnchor),
      ])

      NotificationCenter.default.addObserver(
        self,
        selector: #selector(handleMagnificationEnded),
        name: NSScrollView.didEndLiveMagnifyNotification,
        object: scrollView
      )
      scrollView.contentView.postsBoundsChangedNotifications = true
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(handleVisibleAreaChanged),
        name: NSView.boundsDidChangeNotification,
        object: scrollView.contentView
      )
    }

    @objc private func handleVisibleAreaChanged() {
      scheduleSharpen()
    }

    private func scheduleSharpen() {
      sharpenTask?.cancel()
      guard ZoomSharpenMode.current != .off,
        scrollView.magnification > scrollView.minMagnification + 0.05
      else {
        if scrollView.magnification <= scrollView.minMagnification + 0.01 {
          pageViews.forEach { $0.clearSharpenedPatch() }
        }
        return
      }
      sharpenTask = Task { @MainActor [weak self, sharpenDelay] in
        try? await Task.sleep(for: sharpenDelay)
        guard !Task.isCancelled else { return }
        await self?.sharpenVisiblePages()
      }
    }

    /// Sharpens what is on screen of each zoomed page, a little beyond its edges so a small pan stays sharp.
    private func sharpenVisiblePages() async {
      let mode = ZoomSharpenMode.current
      let magnification = scrollView.magnification
      let backing = window?.backingScaleFactor ?? 2
      let visible = scrollView.contentView.bounds
      for item in pageViews {
        guard let frame = item.displayedImageFrame, let image = item.sharpenSource,
          let pageID = item.sharpenPageID
        else { continue }
        let shown = item.convert(visible, from: contentStack).intersection(frame)
        guard !shown.isEmpty, frame.width > 0, frame.height > 0 else { continue }
        let density = frame.width * magnification * backing / CGFloat(image.width)
        guard density > 1.15 else { continue }  // the page's own pixels are already sharp enough

        let pixelsX = CGFloat(image.width) / frame.width
        let pixelsY = CGFloat(image.height) / frame.height
        var region = CGRect(
          x: (shown.minX - frame.minX) * pixelsX,
          y: (frame.maxY - shown.maxY) * pixelsY,
          width: shown.width * pixelsX,
          height: shown.height * pixelsY
        )
        region = region.insetBy(dx: -region.width * 0.08, dy: -region.height * 0.08)
          .intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height)).integral
        guard region.width >= 16, region.height >= 16 else { continue }

        let key = "\(pageID)|\(mode.rawValue)|\(Int(region.minX / 32)),\(Int(region.minY / 32)),"
          + "\(Int(region.width / 32)),\(Int(region.height / 32))|\(Int(density * 4))"
        guard item.sharpenedKey != key else { continue }
        guard let sharp = await ZoomSharpener.shared.sharpen(image, region: region, density: density, mode: mode)
        else { continue }
        guard !Task.isCancelled, item.sharpenPageID == pageID else { return }
        item.showSharpenedPatch(sharp, region: region, key: key)
      }
    }

    deinit {
      NotificationCenter.default.removeObserver(self)
    }

    private func updatePages() {
      guard let viewModel else { return }
      let pages = currentPageData
      let canSoloPageFromCurrentPresentation =
        renderConfig.supportsPageSoloActions
        && pages.count == 2
        && Set(pages.map(\.pageID)).count == 2

      if pageViews.count != pages.count {
        pageViews.forEach { view in
          view.prepareForDismantle()
          view.removeFromSuperview()
        }
        pageViews = pages.map { _ in NativePageItem() }
        pageViews.forEach { contentStack.addArrangedSubview($0) }
      }

      let targetHeight = bounds.height > 0 ? bounds.height : currentScreenSize.height

      for (index, data) in pages.enumerated() {
        let image = viewModel.preloadedImage(for: data.pageID)
        pageViews[index].update(
          with: data,
          viewModel: viewModel,
          image: image,
          showPageNumber: renderConfig.showPageNumber,
          showPageShadow: renderConfig.showPageShadow,
          enableLiveText: renderConfig.enableLiveText,
          enableImageContextMenu: renderConfig.enableImageContextMenu,
          supportsPageSoloActions: renderConfig.supportsPageSoloActions,
          canSoloPageFromCurrentPresentation: canSoloPageFromCurrentPresentation,
          background: renderConfig.readerBackground,
          readingDirection: readingDirection,
          displayMode: .fit,
          targetHeight: targetHeight
        )
      }
    }

    private func resetMagnification() {
      sharpenTask?.cancel()
      pageViews.forEach { $0.clearSharpenedPatch() }
      isUpdatingMagnification = true
      scrollView.magnification = scrollView.minMagnification
      scrollView.contentView.bounds.origin = .zero
      scrollView.reflectScrolledClipView(scrollView.contentView)
      isUpdatingMagnification = false

      guard tracksGlobalZoomState, let viewModel, viewModel.isZoomed else { return }
      viewModel.isZoomed = false
    }

    @objc private func handleMagnificationEnded() {
      scheduleSharpen()
      guard tracksGlobalZoomState else { return }
      guard !isUpdatingMagnification else { return }
      guard let viewModel else { return }

      let zoomed = scrollView.magnification > (scrollView.minMagnification + 0.01)
      if viewModel.isZoomed != zoomed {
        viewModel.isZoomed = zoomed
      }
    }
  }
#endif
