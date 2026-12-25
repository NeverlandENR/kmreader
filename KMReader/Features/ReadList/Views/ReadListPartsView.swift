//
// ReadListPartsView.swift
//
//

import SwiftUI

/// A guided reading list shown like a show's seasons: a tab per part (cut at the guide pages) and that part's
/// comics as rows. Opens on the part being read, else the first not finished. Lists without parts, and offline, keep the full list.
@MainActor
struct ReadListPartsView<FullList: View>: View {
  let readListId: String
  let readListContext: ReaderReadListContext?
  @ViewBuilder let fullList: FullList

  /// This list's own rating filter; the parts ignore the other (shared) list filters.
  @State private var ratingFilter: ComicRatingFilter = .all
  @State private var parts: [ReadListPart]?
  @State private var selectedPartId: Int?
  @State private var showsAll = false
  @State private var loadedFor: String?
  private let logger = AppLogger(.dashboard)

  private var selectedPart: ReadListPart? {
    parts?.first { $0.id == selectedPartId } ?? parts?.first
  }

  /// The comic the list continues with, the same one its Continue button opens.
  private var continuationBookId: String? {
    ReadListReadingService.shared.continuations.first { $0.readListId == readListId }?.bookId
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let parts, !showsAll {
        HStack {
          ComicRatingFilterMenu(selection: $ratingFilter, readListId: readListId)
          Spacer()
        }
        .padding(.horizontal)
        partTabs(parts)
        if let part = selectedPart {
          LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(part.bookIds, id: \.self) { bookId in
              BookQueryItemView(
                bookId: bookId,
                layout: .list,
                showSeriesTitle: true,
                readListContext: readListContext
              )
              .padding(.horizontal)
              .padding(.vertical, 4)
              Divider().padding(.leading)
            }
          }
          .id(part.id)
          .transition(.opacity)
        }
      } else {
        if parts != nil {
          Button(String(localized: "Show Parts")) {
            withAnimation(.easeInOut(duration: 0.2)) { showsAll = false }
          }
          .adaptiveButtonStyle(.bordered)
          .padding(.horizontal)
        }
        fullList
      }
    }
    .animation(.easeInOut(duration: 0.2), value: selectedPartId)
    .task(id: readListId) {
      ratingFilter = ComicRatingFilter.stored(for: readListId)
      await load()
    }
    .onChange(of: continuationBookId) {
      if let partId = partBeingRead(in: parts) { selectedPartId = partId }
    }
    .onChange(of: ratingFilter) { _, filter in
      ComicRatingFilter.store(filter, for: readListId)
      Task { await load() }
    }
  }

  private func partTabs(_ parts: [ReadListPart]) -> some View {
    ScrollViewReader { proxy in
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(parts) { part in
            let isSelected = part.id == selectedPart?.id
            Button {
              selectedPartId = part.id
            } label: {
              VStack(alignment: .leading, spacing: 2) {
                Text(part.title)
                  .font(.subheadline.weight(isSelected ? .bold : .medium))
                  .lineLimit(1)
                Text(
                  part.readCount == part.comicCount && part.comicCount > 0
                    ? String(localized: "Done")
                    : "\(part.readCount)/\(part.comicCount)"
                )
                .font(.caption2)
                .foregroundStyle(isSelected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
              }
              .padding(.horizontal, 12)
              .padding(.vertical, 6)
              .background(
                Capsule().fill(isSelected ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12))
              )
            }
            .buttonStyle(.plain)
            .id(part.id)
          }

          Button(String(localized: "All Comics")) {
            withAnimation(.easeInOut(duration: 0.2)) { showsAll = true }
          }
          .adaptiveButtonStyle(.bordered)
        }
        .padding(.horizontal)
      }
      .onAppear {
        if let selected = selectedPart?.id { proxy.scrollTo(selected, anchor: .center) }
      }
      .onChange(of: selectedPart?.id) { _, selected in
        guard let selected else { return }
        withAnimation(.appCurve()) { proxy.scrollTo(selected, anchor: .center) }
      }
    }
  }

  private func partBeingRead(in parts: [ReadListPart]?) -> Int? {
    guard let continuationBookId else { return nil }
    return parts?.first { $0.bookIds.contains(continuationBookId) }?.id
  }

  private func load() async {
    do {
      let page = try await SyncService.syncReadListBooks(
        readListId: readListId,
        page: 0,
        size: 2000,
        browseOpts: {
          var options = ReadListBookBrowseOptions()
          options.ratingFilter = ratingFilter
          return options
        }(),
        libraryIds: nil
      )
      let found = ReadListPart.split(page.content)
      parts = found
      if loadedFor != readListId || selectedPartId == nil {
        loadedFor = readListId
        selectedPartId =
          partBeingRead(in: found) ?? found?.first { $0.readCount < $0.comicCount }?.id ?? found?.first?.id
      }
    } catch {
      logger.debug("Parts of read list \(readListId) not loaded: \(error)")
      parts = nil
    }
  }
}
