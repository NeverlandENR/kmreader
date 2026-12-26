//
// ReadListDetailWideLayoutView.swift
//
//

import SwiftUI

/// Wide read list detail (iPad regular width, macOS wide windows): the rail
/// carries identity and the action card (cover, hero info, book count,
/// offline actions); the books list flows in the right column.
struct ReadListDetailWideLayoutView<Hint: View, Actions: View>: View {
  let readList: ReadList
  let item: ReadListDisplayItem?
  let readListId: String
  let availableWidth: CGFloat
  @Binding var showFilterSheet: Bool
  @Binding var showSavedFilters: Bool
  @Bindable var selection: BatchSelectionModel
  @ViewBuilder let hint: Hint
  @ViewBuilder let actions: Actions

  var body: some View {
    // A show-like page: banner header across the width, then the list's parts as tabs.
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        ReadListShowHeaderView(readList: readList)

        hint
          .padding(.horizontal)

        if item != nil {
          ReadListPartsView(
            readListId: readListId,
            readListContext: ReaderReadListContext(id: readList.id, name: readList.name)
          ) {
            actions
          } fullList: {
            BooksListViewForReadList(
              readListId: readListId,
              showFilterSheet: $showFilterSheet,
              showSavedFilters: $showSavedFilters,
              selection: selection
            )
          }
        }

        DetailTimestampsView(
          created: readList.createdDate, lastModified: readList.lastModifiedDate
        )
        .padding(.horizontal)
      }
      .padding(.vertical)
    }
  }
}
