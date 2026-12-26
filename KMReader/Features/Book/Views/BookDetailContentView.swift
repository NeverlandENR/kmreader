//
// BookDetailContentView.swift
//
//

import SwiftUI

struct BookDetailContentView: View {
  let book: Book
  let downloadStatus: DownloadStatus?
  let protectionSources: [OfflineProtectionSource]
  let inSheet: Bool
  let readLists: [SidebarReadListItem]

  @AppStorage("thumbnailBlurUnreadCovers") private var thumbnailBlurUnreadCovers: Bool = false

  /// Measured width driving the centered/leading header switch. Defaults wide
  /// where the leading layout can engage (iPad, macOS) so the first frame
  /// doesn't flash centered.
  #if os(macOS)
    @State private var contentWidth: CGFloat = .infinity
  #else
    @State private var contentWidth: CGFloat = PlatformHelper.isPad ? .infinity : 0
  #endif

  private let collapsedLinkLimit = 6

  init(
    book: Book,
    downloadStatus: DownloadStatus?,
    protectionSources: [OfflineProtectionSource] = [],
    inSheet: Bool,
    readLists: [SidebarReadListItem] = []
  ) {
    self.book = book
    self.downloadStatus = downloadStatus
    self.protectionSources = protectionSources
    self.inSheet = inSheet
    self.readLists = readLists
  }

  private var coverBlurRadius: CGFloat {
    thumbnailBlurUnreadCovers && book.isUnread ? CoverBlurStyle.unreadRadius : 0
  }

  private var isNarrowLayout: Bool {
    contentWidth < LayoutConfig.detailWideLayoutMinimumWidth
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Group {
        DetailHeroView(
          id: book.id,
          type: .book,
          contentBlurRadius: coverBlurRadius
        ) {
          VStack(alignment: isNarrowLayout ? .center : .leading, spacing: 6) {
            if !inSheet {
              NavigationLink(value: NavDestination.seriesDetail(seriesId: book.seriesId)) {
                HStack(spacing: 4) {
                  Image(systemName: ContentIcon.series)
                  Text(book.seriesTitle)
                    .lineLimit(1)
                  Image(systemName: "chevron.right")
                    .font(.caption2)
                }
                .font(.subheadline)
                .foregroundColor(.secondary)
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
            }

            DetailTitleView(title: book.readerChapterTitle)

            DetailChipFlow(items: authorItems, collapsedLimit: 4)

            DetailHeroMetadataGroup {
              if let releaseDate = book.metadata.releaseDate {
                Text(BookReleaseDateText.text(for: releaseDate))
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }

              if let isbn = book.metadata.isbn, !isbn.isEmpty {
                DetailMetadataRow(
                  systemImage: "barcode",
                  text: Text(isbn)
                )
              }
            }
          }
        }

        VStack(alignment: .leading, spacing: 10) {
          BookReadingStatusSection(
            book: book,
            downloadStatus: downloadStatus,
            protectionSources: protectionSources
          )

          if !inSheet {
            BookActionsSection(
              book: book,
              downloadStatus: downloadStatus
            )
          }
        }
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, alignment: isNarrowLayout ? .center : .leading)
      }
      .environment(\.detailHeroCentered, isNarrowLayout)

      if let summary = book.metadata.summary, !summary.isEmpty {
        ExpandableSummaryView(
          summary: summary,
          titleIcon: nil,
          subtitle: nil,
          titleStyle: .headline
        )
      }

      NotableEntityChipFlows(
        entities: book.metadata.notableEntities ?? [],
        target: .books
      )

      DetailChipFlow(items: tagItems, collapsedLimit: collapsedLinkLimit, glass: false)

      DetailChipFlow(items: linkItems, collapsedLimit: collapsedLinkLimit)

      DetailMembershipSection(readLists: readLists)

      BookMediaInfoSection(book: book)
    }
    .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { contentWidth = $0 }
  }

  private var authorItems: [DetailChipFlow.Item] {
    (book.metadata.authors ?? []).sortedByRole().map {
      .init(
        title: $0.name,
        systemImage: $0.role.icon,
        destination: .navigate(MetadataFilterHelper.booksDestinationForAuthor($0.name))
      )
    }
  }

  private var tagItems: [DetailChipFlow.Item] {
    ComicRating.excludingRatings(book.metadata.tags ?? []).localizedSorted().map {
      .init(
        title: $0,
        systemImage: "tag",
        destination: .navigate(MetadataFilterHelper.booksDestinationForTag($0))
      )
    }
  }

  private var linkItems: [DetailChipFlow.Item] {
    (book.metadata.links ?? []).compactMap { link in
      URL(string: link.url).map {
        .init(title: link.label, systemImage: "link", destination: .external($0))
      }
    }
  }
}
