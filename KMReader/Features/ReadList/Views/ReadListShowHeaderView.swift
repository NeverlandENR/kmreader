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

  private var continuation: ReadListContinuation? {
    ReadListReadingService.shared.continuations.first { $0.readListId == readList.id }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ZStack(alignment: .bottomLeading) {
        backdrop
          .frame(maxWidth: .infinity)
          .frame(height: headerHeight)
          .clipped()

        LinearGradient(
          colors: [.black.opacity(0.9), .black.opacity(0.4), .clear],
          startPoint: .bottom,
          endPoint: .top
        )

        HStack(alignment: .bottom, spacing: 24) {
          ThumbnailImage(id: readList.id, type: .readlist, shadowStyle: .basic, width: 170, cornerRadius: 10)
          info
        }
        .padding(28)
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
      ThumbnailImage(id: readList.id, type: .readlist, shadowStyle: .none, contentBlurRadius: 30, cornerRadius: 0,
        isTransitionSource: false, preserveAspectRatioOverride: false)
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

      ReadListBookCountView(readList: readList)
        .foregroundStyle(.white.opacity(0.8))

      if !readList.summary.isEmpty {
        Text(readList.summary)
          .font(.subheadline)
          .foregroundStyle(.white.opacity(0.85))
          .lineLimit(showsFullSummary ? nil : 3)
          .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { showsFullSummary.toggle() } }
          .frame(maxWidth: 640, alignment: .leading)
      }

      if let continuation {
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
          .tint(.white)
          .foregroundStyle(.black)

          VStack(alignment: .leading, spacing: 2) {
            Text(String(localized: "Up next: \(continuation.bookTitle)"))
              .font(.caption.weight(.semibold))
              .lineLimit(1)
            ReadListContinuationProgressText(continuation: continuation)
              .font(.caption2)
          }
          .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.top, 4)
      }
    }
  }
}
