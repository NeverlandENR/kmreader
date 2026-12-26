//
// BooksListViewForSeries.swift
//
//

import SwiftUI

// Books list view for series detail
struct BooksListViewForSeries: View {
  let seriesId: String
  @Bindable var bookViewModel: BookViewModel
  @Binding var showFilterSheet: Bool
  @Binding var showSavedFilters: Bool
  @Bindable var selection: BatchSelectionModel
  /// The comic reading continues with; highlighted, and loaded even when it is pages away.
  var nextBookId: String? = nil
  /// Set once to `nextBookId` when its row is in the list, for a layout whose list scrolls on its own.
  var scrollTarget: Binding<String?>? = nil

  @AppStorage("seriesDetailLayout") private var layoutMode: BrowseLayoutMode = .list
  @AppStorage("seriesBookBrowseOptions") private var browseOpts: BookBrowseOptions =
    BookBrowseOptions()
  @AppStorage("currentAccount") private var current: Current = .init()
  @AppStorage("isOffline") private var isOffline: Bool = false

  @State private var loadedSeriesId: String?
  @State private var seriesBookIds: [String] = []
  @State private var hasOpenedOnNextBook = false
  /// The jump to a row that is not laid out yet lands near it; its appearance finishes the job.
  @State private var centersNextBookOnAppear = false

  private var selectableBookIds: [String] {
    BatchSelectionModel.candidateIds(
      members: seriesBookIds,
      loaded: bookViewModel.pagination.currentItems.map(\.id),
      isFiltered: browseOpts.hasActiveFilters(includeDownloadFilter: !current.isLocal)
    )
  }

  private var supportsSelectionMode: Bool {
    #if os(tvOS)
      return false
    #else
      return true
    #endif
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        BookFilterView(
          browseOpts: $browseOpts,
          showFilterSheet: $showFilterSheet,
          showSavedFilters: $showSavedFilters,
          filterType: .seriesBooks,
          seriesId: seriesId,
          layoutMode: $layoutMode
        )

        if supportsSelectionMode && !selection.isActive && current.capabilities.canModifyCatalog {
          Button {
            selection.enter()
          } label: {
            Image(systemName: "checkmark.circle")
          }
          .adaptiveButtonStyle(.bordered)
          .optimizedControlSize()
          .transition(.opacity.combined(with: .scale))
        }
      }
      .padding(.horizontal)

      ScrollViewReader { proxy in
        SeriesBooksQueryView(
          seriesId: seriesId,
          bookViewModel: bookViewModel,
          browseOpts: browseOpts,
          browseLayout: layoutMode,
          isSelectionMode: supportsSelectionMode && selection.isActive,
          selectedBookIds: $selection.selectedIds,
          nextBookId: nextBookId,
          onNextBookAppear: {
            guard centersNextBookOnAppear, let nextBookId else { return }
            centersNextBookOnAppear = false
            proxy.scrollTo(nextBookId, anchor: .center)
          }
        )
      }
    }
    .task(id: seriesId) {
      // Selection lives on the shell and survives wide-layout recreation.
      if selection.isActive {
        await loadAllSeriesBookIds()
      }
      guard loadedSeriesId != seriesId else { return }
      await refreshBooks(refresh: true)
      guard !Task.isCancelled else { return }
      loadedSeriesId = seriesId
    }
    .task(id: "\(loadedSeriesId ?? "")|\(nextBookId ?? "")") {
      await openOnNextBook()
    }
    .onChange(of: browseOpts) {
      selection.clearSelection()
      Task {
        await refreshBooks(refresh: true)
      }
    }
    .onChange(of: selectableBookIds, initial: true) { _, ids in
      selection.candidateIds = ids
    }
    .onChange(of: selection.isActive) { _, isActive in
      if isActive {
        Task {
          await loadAllSeriesBookIds()
        }
      }
    }
    .onChange(of: selection.reloadID) { _, _ in
      Task {
        let loadID = bookViewModel.pagination.loadID
        await bookViewModel.waitForActiveLoad()
        // A full refresh during the wait (e.g. a filter change) owns the list now.
        guard bookViewModel.pagination.loadID == loadID else { return }
        await loadAllSeriesBookIds()
        await bookViewModel.revalidateSeriesBooks(seriesId: seriesId, browseOpts: browseOpts)
      }
    }
  }

  private func openOnNextBook() async {
    guard let scrollTarget, let nextBookId, loadedSeriesId == seriesId, !hasOpenedOnNextBook else { return }
    while !bookViewModel.pagination.items.contains(where: { $0.id == nextBookId }) {
      let loadedCount = bookViewModel.pagination.items.count
      guard bookViewModel.pagination.hasMorePages else { return }
      await refreshBooks(refresh: false)
      guard !Task.isCancelled else { return }
      // A failed page, or a filter that leaves the comic out, ends the search.
      guard bookViewModel.pagination.items.count > loadedCount else { return }
    }
    hasOpenedOnNextBook = true
    // The first rows already show it.
    guard bookViewModel.pagination.items.prefix(4).allSatisfy({ $0.id != nextBookId }) else { return }
    centersNextBookOnAppear = true
    scrollTarget.wrappedValue = nextBookId
  }

  private func loadAllSeriesBookIds() async {
    guard let database = try? await DatabaseOperator.database() else { return }
    seriesBookIds = await database.fetchAllSeriesBookIds(
      seriesId: seriesId,
      instanceId: current.instanceId
    )
  }

  private func refreshBooks(refresh: Bool) async {
    await bookViewModel.loadSeriesBooks(
      seriesId: seriesId,
      browseOpts: browseOpts,
      refresh: refresh
    )
  }
}
