//
// ComicRatingFilterMenu.swift
//
//

import SwiftUI

/// Chip-row menu that narrows a reading list by its chart ratings ("rating a+" … tags).
struct ComicRatingFilterMenu: View {
  @Binding var selection: ComicRatingFilter
  /// The list the skip switch applies to; nil hides the switch.
  var readListId: String? = nil

  /// Comma-separated list ids; AppConfig.readListsSkippingLowRated reads the same key.
  @AppStorage("readListsSkippingLowRated") private var skippingListIds: String = ""

  private var skipsLowRated: Binding<Bool> {
    Binding(
      get: {
        guard let readListId else { return false }
        return skippingListIds.split(separator: ",").contains { $0 == readListId }
      },
      set: { isOn in
        guard let readListId else { return }
        var ids = Set(skippingListIds.split(separator: ",").map(String.init))
        if isOn { ids.insert(readListId) } else { ids.remove(readListId) }
        skippingListIds = ids.sorted().joined(separator: ",")
        // The list's "Up next" (home banner, Continue) follows the switch at once.
        Task { _ = await ReadListReadingService.shared.refreshSnapshot() }
      }
    )
  }

  var body: some View {
    Menu {
      Picker(selection: $selection) {
        ForEach(ComicRatingFilter.allCases) { filter in
          Text(filter.displayName).tag(filter)
        }
      } label: {
        EmptyView()
      }
      .pickerStyle(.inline)
      .labelsHidden()

      if readListId != nil {
        Divider()
        Toggle(String(localized: "Skip D and Optional When Reading On"), isOn: skipsLowRated)
      }
    } label: {
      Label(selection.displayName, systemImage: "star")
        .font(.caption)
        .fontWeight(.medium)
    }
    .fixedSize()
    .adaptiveButtonStyle(selection.isActive ? .borderedProminent : .bordered)
    .optimizedControlSize()
  }
}
