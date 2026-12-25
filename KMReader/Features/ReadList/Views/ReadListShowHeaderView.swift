//
// ReadListShowHeaderView.swift
//
//

import SwiftUI

/// The top of a reading list page, laid out like a show's page: the list's banner art across the width, its
/// poster, name, summary and progress, and one button that resumes the list where the reader left it.
@MainActor
struct ReadListShowHeaderView<Actions: View>: View {
  let readList: ReadList
  @ViewBuilder let actions: Actions

  @Environment(\.readerActions) private var readerActions
  @State private var banners = ReadListBannerStore.shared
  @State private var showsFullSummary = false
  @State private var width: CGFloat = 1000

  private var headerHeight: CGFloat {
    min(max(width / DashboardHeroView.bannerAspect, 300), 560)
  }

  private let inset: CGFloat = 28
  private let posterWidth: CGFloat = 170
  private let posterSpacing: CGFloat = 24

  /// The space before the banner art's covers; nil on the blurred fallback, which has none to keep clear of.
  private var clearWidth: CGFloat? {
    guard banners.banner(for: readList.id) != nil else { return nil }
    return width * DashboardHeroView.bannerArtStart - inset - 8
  }

  /// The poster gives way when it would leave the text too narrow beside the covers.
  private var showsPoster: Bool {
    guard let clearWidth else { return true }
    return clearWidth - posterWidth - posterSpacing >= 260
  }

  private var infoWidth: CGFloat {
    guard let clearWidth else { return 640 }
    return min(showsPoster ? clearWidth - posterWidth - posterSpacing : clearWidth, 640)
  }

  private var continuation: ReadListContinuation? {
    ReadListReadingService.shared.continuations.first { $0.readListId == readList.id }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ZStack(alignment: .bottomLeading) {
        // As an overlay the filled image has no say in the width; in the layout it kept the window from narrowing.
        Color.clear
          .frame(height: headerHeight)
          .overlay { backdrop }
          .clipped()

        LinearGradient(
          colors: [.black.opacity(0.9), .black.opacity(0.4), .clear],
          startPoint: .bottom,
          endPoint: .top
        )

        HStack(alignment: .bottom, spacing: posterSpacing) {
          if showsPoster {
            ThumbnailImage(
              id: readList.id, type: .readlist, shadowStyle: .basic, width: posterWidth, cornerRadius: 10)
          }
          info
            .frame(maxWidth: infoWidth, alignment: .leading)
        }
        .padding(inset)
        // The banner is dark in both appearances.
        .environment(\.colorScheme, .dark)
      }
      .frame(height: headerHeight)
      .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
      .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
      .padding(.horizontal)

      DetailActionCard {
        actions
      }
      .frame(maxWidth: 520, alignment: .leading)
      .padding(.horizontal)
    }
    .task(id: readList.id) {
      await banners.load(readListId: readList.id)
    }
  }

  @ViewBuilder
  private var backdrop: some View {
    if let banner = banners.banner(for: readList.id) {
      Image(platformImage: banner)
        .resizable()
        .aspectRatio(contentMode: .fill)
    } else {
      ThumbnailImage(
        id: readList.id, type: .readlist, shadowStyle: .none, contentBlurRadius: 30, cornerRadius: 0,
        isTransitionSource: false, preserveAspectRatioOverride: false
      )
      .scaleEffect(1.5)
      .overlay(Color.black.opacity(0.3))
    }
  }

  private var info: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(readList.name)
        .font(.system(size: 32, weight: .heavy))
        .foregroundStyle(.white)
        .lineLimit(2)
        .minimumScaleFactor(0.7)

      ReadListBookCountView(readList: readList)
        .foregroundStyle(.white.opacity(0.8))

      if !readList.summary.isEmpty {
        Text(readList.summary)
          .font(.subheadline)
          .foregroundStyle(.white.opacity(0.85))
          .lineLimit(showsFullSummary ? nil : 3)
          .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { showsFullSummary.toggle() } }
      }

      if let continuation {
        VStack(alignment: .leading, spacing: 10) {
          VStack(alignment: .leading, spacing: 2) {
            Text(String(localized: "Up next: \(continuation.bookTitle)"))
              .font(.caption.weight(.semibold))
              .lineLimit(1)
            ReadListContinuationProgressText(continuation: continuation, showsBookProgress: false)
              .font(.caption2)
          }
          .foregroundStyle(.white.opacity(0.85))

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
        }
        .padding(.top, 4)
      }
    }
  }
}
