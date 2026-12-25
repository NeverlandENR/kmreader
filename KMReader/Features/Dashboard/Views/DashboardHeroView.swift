//
// DashboardHeroView.swift
//
//

import SwiftUI

/// The home screen's banner: the read list read most recently, on its wide banner art (or its next comic's
/// cover, blurred), with how far along it is and one button that continues it.
@MainActor
struct DashboardHeroView: View {
  let continuation: ReadListContinuation

  @Environment(\.readerActions) private var readerActions
  @State private var banners = ReadListBannerStore.shared
  @State private var isHovering = false

  private var progress: Double {
    guard continuation.bookCount > 0 else { return 0 }
    return Double(continuation.booksRead) / Double(continuation.bookCount)
  }

  /// The banner art's shape (2560x1100 from the Comics bot), so its covers show whole.
  static let bannerAspect: CGFloat = 2560 / 1100

  /// Where the covers start on the banner art, as a share of its width; the space before them is for text.
  static let bannerArtStart: CGFloat = 0.4

  private static let inset: CGFloat = 28

  @State private var width: CGFloat = 1000

  /// Beside banner art the text ends before the covers; the blurred fallback has nothing to keep clear of.
  private var detailsWidth: CGFloat {
    guard banners.banner(for: continuation.readListId) != nil else { return 504 }
    return min(max(width * Self.bannerArtStart - Self.inset - 8, 250), 504)
  }

  private var heroHeight: CGFloat {
    min(max(width / Self.bannerAspect, 260), 620)
  }

  var body: some View {
    ZStack(alignment: .bottomLeading) {
      // As an overlay the filled image has no say in the width; in the layout it kept the window from narrowing.
      Color.clear
        .frame(height: heroHeight)
        .overlay { backdrop }
        .clipped()

      LinearGradient(
        colors: [.black.opacity(0.85), .black.opacity(0.35), .clear],
        startPoint: .bottomLeading,
        endPoint: .topTrailing
      )

      details
        .frame(maxWidth: detailsWidth, alignment: .leading)
        .padding(.leading, Self.inset)
        .padding(.vertical, 24)
        // The banner is dark in both appearances.
        .environment(\.colorScheme, .dark)
    }
    .frame(height: heroHeight)
    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    .shadow(color: .black.opacity(isHovering ? 0.35 : 0.2), radius: isHovering ? 18 : 10, y: 6)
    .scaleEffect(isHovering ? 1.005 : 1)
    .animation(.easeOut(duration: 0.25), value: isHovering)
    .onHover { isHovering = $0 }
    .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
    .padding(.horizontal)
    .padding(.vertical, 12)
    .task(id: continuation.readListId) {
      await banners.load(readListId: continuation.readListId)
    }
  }

  @ViewBuilder
  private var backdrop: some View {
    if let banner = banners.banner(for: continuation.readListId) {
      Image(platformImage: banner)
        .resizable()
        .aspectRatio(contentMode: .fill)
        .transition(.opacity)
    } else {
      ThumbnailImage(
        id: continuation.bookId,
        type: .book,
        shadowStyle: .none,
        contentBlurRadius: 30,
        cornerRadius: 0,
        isTransitionSource: false,
        preserveAspectRatioOverride: false
      )
      .scaleEffect(1.2)
      .overlay(Color.black.opacity(0.3))
    }
  }

  private var details: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(String(localized: "Continue Your List").uppercased())
        .font(.caption.weight(.bold))
        .foregroundStyle(.white.opacity(0.7))
        .tracking(1.2)

      Text(continuation.readListName)
        .font(.system(size: 34, weight: .heavy))
        .foregroundStyle(.white)
        .lineLimit(2)
        .minimumScaleFactor(0.7)
        .shadow(color: .black.opacity(0.4), radius: 6)

      Text(String(localized: "Up next: \(continuation.bookTitle)"))
        .font(.headline)
        .foregroundStyle(.white.opacity(0.9))
        .lineLimit(1)

      VStack(alignment: .leading, spacing: 4) {
        ProgressView(value: progress)
          .tint(.white)
          .frame(maxWidth: 220)
        ReadListContinuationProgressText(continuation: continuation, showsBookProgress: false)
          .font(.caption)
          .foregroundStyle(.white.opacity(0.75))
      }

      HStack(spacing: 12) {
        Button {
          readerActions.open(continuation: continuation)
        } label: {
          Label(
            continuation.bookProgress == nil ? String(localized: "Read") : String(localized: "Continue"),
            systemImage: "play.fill"
          )
          .font(.headline)
          .padding(.horizontal, 10)
          .padding(.vertical, 4)
        }
        .adaptiveButtonStyle(.borderedProminent)

        NavigationLink(value: NavDestination.readListDetail(readListId: continuation.readListId)) {
          Label(String(localized: "View List"), systemImage: "list.bullet")
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
        }
        .adaptiveButtonStyle(.bordered)
        .tint(.white)
      }
      .padding(.top, 4)
    }
  }
}
