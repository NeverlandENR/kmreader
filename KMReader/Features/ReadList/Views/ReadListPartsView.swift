//
// ReadListPartsView.swift
//
//

import SwiftUI

/// A guided reading list shown like a show's seasons: a tab per part (cut at the guide pages) and that part's
/// comics as rows. Opens on the part being read, else the first not finished. Lists without parts, and offline, keep the full list.
@MainActor
struct ReadListPartsView<Actions: View, FullList: View>: View {
  let readListId: String
  let readListContext: ReaderReadListContext?
  /// The list's download controls, on one row with the rating filter.
  @ViewBuilder let actions: Actions
  @ViewBuilder let fullList: FullList

  /// This list's own rating filter; the parts ignore the other (shared) list filters.
  @State private var ratingFilter: ComicRatingFilter = .all
  @State private var parts: [ReadListPart]?
  @State private var selectedPartId: Int?
  @State private var showsAll = false
  @State private var loadedFor: String?
  /// Parts whose comics before the next one the reader asked to see.
  @State private var partsShowingEarlier: Set<Int> = []
  /// Until the first load settles, the page holds the parts' shape instead of flashing the full list.
  @State private var isLoading = true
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
      HStack(spacing: 12) {
        if parts != nil || isLoading {
          if showsAll {
            Button(String(localized: "Show Parts")) {
              withAnimation(.easeInOut(duration: 0.2)) { showsAll = false }
            }
            .adaptiveButtonStyle(.bordered)
            .optimizedControlSize()
          } else {
            ComicRatingFilterMenu(selection: $ratingFilter, readListId: readListId)
          }
        }
        actions
          .fixedSize(horizontal: true, vertical: false)
      }
      .padding(.horizontal)

      if isLoading {
        loadingPlaceholder
      } else if let parts, !showsAll {
        partTabs(parts)
        if let part = selectedPart {
          LazyVStack(alignment: .leading, spacing: 0) {
            let earlierCount = hiddenEarlierCount(in: part)
            if earlierCount > 0 {
              Button {
                withAnimation(.appCurve()) { _ = partsShowingEarlier.insert(part.id) }
              } label: {
                Label("Show \(earlierCount) earlier comics", systemImage: "chevron.up")
                  .contentShape(Rectangle())
              }
              .adaptiveButtonStyle(.bordered)
              .optimizedControlSize()
              .padding(.horizontal)
              .padding(.vertical, 8)
            }
            ForEach(part.bookIds.dropFirst(earlierCount), id: \.self) { bookId in
              BookQueryItemView(
                bookId: bookId,
                layout: .list,
                showSeriesTitle: true,
                readListContext: readListContext,
                isNext: bookId == continuationBookId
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
        fullList
      }
    }
    .animation(.easeInOut(duration: 0.2), value: selectedPartId)
    .task(id: readListId) {
      ratingFilter = ComicRatingFilter.stored(for: readListId)
      isLoading = true
      await load()
      guard !Task.isCancelled else { return }
      isLoading = false
    }
    .onChange(of: continuationBookId) {
      if let partId = partBeingRead(in: parts) { selectedPartId = partId }
    }
    .onChange(of: ratingFilter) { _, filter in
      ComicRatingFilter.store(filter, for: readListId)
      Task { await load() }
    }
  }

  private var loadingPlaceholder: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        ForEach([78, 96, 120, 156, 132], id: \.self) { width in
          Capsule()
            .fill(Color.secondary.opacity(0.12))
            .frame(width: width, height: 44)
        }
      }
      ForEach(0..<4, id: \.self) { _ in
        CardPlaceholder(layout: .list, kind: .book)
      }
    }
    .padding(.horizontal)
    .accessibilityHidden(true)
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
                  .font(.subheadline.weight(.semibold))
                  .lineLimit(1)
                if part.readCount > 0 {
                  Text(
                    part.readCount == part.comicCount
                      ? String(localized: "Done")
                      : String(localized: "\(part.readCount) of \(part.comicCount)")
                  )
                  .font(.caption2)
                  .foregroundStyle(isSelected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                }
              }
              .padding(.horizontal, 12)
              .padding(.vertical, 6)
              .frame(maxHeight: .infinity)
              .contentShape(Capsule())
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
        // Parts without a count stay as tall as those with one.
        .fixedSize(horizontal: false, vertical: true)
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

  /// How many rows come before the next comic, so the part opens on it. A row or two is not worth hiding.
  private func hiddenEarlierCount(in part: ReadListPart) -> Int {
    guard !partsShowingEarlier.contains(part.id), let continuationBookId,
      let index = part.bookIds.firstIndex(of: continuationBookId), index > 2
    else { return 0 }
    return index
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
