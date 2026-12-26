//
// OneShotDetailContentView.swift
//
//

import SwiftUI

struct OneShotDetailContentView: View {
  let book: Book
  let series: Series
  let downloadStatus: DownloadStatus?
  let protectionSources: [OfflineProtectionSource]
  let inSheet: Bool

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
    series: Series,
    downloadStatus: DownloadStatus?,
    protectionSources: [OfflineProtectionSource] = [],
    inSheet: Bool
  ) {
    self.book = book
    self.series = series
    self.downloadStatus = downloadStatus
    self.protectionSources = protectionSources
    self.inSheet = inSheet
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
            HStack(alignment: .bottom, spacing: 8) {
              if isNarrowLayout {
                Spacer(minLength: 0)
              }
              DetailTitleView(title: book.metadata.title)
              if let ageRating = series.metadata.ageRating, ageRating > 0 {
                AgeRatingBadge(ageRating: ageRating)
              }
              Spacer(minLength: 0)
            }

            DetailChipFlow(items: creatorItems, collapsedLimit: 4)

            DetailHeroMetadataGroup {
              if let releaseDate = book.metadata.releaseDate {
                Text(BookReleaseDateText.text(for: releaseDate))
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }
              if let language = series.metadata.language, !language.isEmpty {
                DetailMetadataRow(
                  systemImage: "globe",
                  text: Text(LanguageCodeHelper.displayName(for: language))
                )
              }
              if let direction = series.metadata.readingDirection, !direction.isEmpty {
                DetailMetadataRow(
                  systemImage: ReadingDirection.fromString(direction).icon,
                  text: Text(ReadingDirection.fromString(direction).displayName)
                )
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

      NotableEntityChipFlows(entities: book.metadata.notableEntities ?? [], target: .books)

      DetailChipFlow(items: genreItems, collapsedLimit: collapsedLinkLimit, glass: false)

      DetailChipFlow(items: tagItems, collapsedLimit: collapsedLinkLimit, glass: false)

      DetailChipFlow(items: linkItems, collapsedLimit: collapsedLinkLimit)

      SeriesAlternateTitlesView(series: series)

      BookMediaInfoSection(book: book)
    }
    .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { contentWidth = $0 }
  }

  private var creatorItems: [DetailChipFlow.Item] {
    var items: [DetailChipFlow.Item] = []
    if let publisher = series.metadata.publisher, !publisher.isEmpty {
      items.append(
        .init(
          title: publisher,
          systemImage: "building.2",
          destination: .navigate(MetadataFilterHelper.seriesDestinationForPublisher(publisher))
        )
      )
    }
    items += (book.metadata.authors ?? []).sortedByRole().map {
      .init(
        title: $0.name,
        systemImage: $0.role.icon,
        destination: .navigate(MetadataFilterHelper.seriesDestinationForAuthor($0.name))
      )
    }
    return items
  }

  private var genreItems: [DetailChipFlow.Item] {
    (series.metadata.genres ?? []).localizedSorted().map {
      .init(
        title: $0,
        systemImage: "theatermasks",
        destination: .navigate(MetadataFilterHelper.seriesDestinationForGenre($0))
      )
    }
  }

  private var tagItems: [DetailChipFlow.Item] {
    ComicRating.excludingRatings(book.metadata.tags ?? []).localizedSorted().map {
      .init(
        title: $0,
        systemImage: "tag",
        destination: .navigate(MetadataFilterHelper.seriesDestinationForTag($0))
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
