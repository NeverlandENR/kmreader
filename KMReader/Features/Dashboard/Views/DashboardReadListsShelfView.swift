//
// DashboardReadListsShelfView.swift
//
//

import SwiftUI

/// The home screen's row of reading lists as posters, most recently changed first.
@MainActor
struct DashboardReadListsShelfView: View {
  let libraryIds: [String]

  /// Starts from the last visit's lists, so the row is there at once and nothing below it moves.
  @State private var readListIds = DashboardSectionCacheStore.shared.ids(for: .readListsInProgress)
  private let logger = AppLogger(.dashboard)

  var body: some View {
    if !readListIds.isEmpty {
      VStack(alignment: .leading, spacing: 8) {
        NavigationLink(value: NavDestination.browseReadLists(scope: LibraryScopeSelectionStore.shared.scope)) {
          HStack {
            Text(String(localized: "Your Reading Lists"))
              .font(.title2)
              .bold()
              .fontDesign(.serif)
            Image(systemName: "chevron.right")
              .foregroundStyle(.secondary)
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .padding(.top, LayoutConfig.dashboardSectionTopPadding)
        #if os(macOS)
          .padding(.leading, 16)
        #endif

        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: LayoutConfig.defaultSpacing) {
            ForEach(readListIds, id: \.self) { readListId in
              ReadListQueryItemView(readListId: readListId, layout: .largeGrid) {
                readListIds.removeAll { $0 == readListId }
              }
              .frame(width: LayoutConfig.largeGridCardWidth)
            }
          }
          .padding(.horizontal)
          #if os(macOS)
            .padding(.leading, 16)
          #endif
        }
      }
      .padding(.vertical, 8)
    }
    Color.clear
      .frame(height: 0)
      .task(id: libraryIds) { await load() }
  }

  private func load() async {
    do {
      let page = try await ReadListService.getReadLists(
        libraryIds: libraryIds.isEmpty ? nil : libraryIds,
        size: 30,
        sort: "lastModifiedDate,desc"
      )
      readListIds = page.content.map(\.id)
      DashboardSectionCacheStore.shared.updateIfChanged(section: .readListsInProgress, ids: readListIds)
    } catch {
      logger.debug("Reading lists row not loaded: \(error)")
    }
  }
}
