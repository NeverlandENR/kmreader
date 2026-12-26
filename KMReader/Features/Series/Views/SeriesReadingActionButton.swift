//
// SeriesReadingActionButton.swift
//
//

import SwiftUI

/// Inline primary continue-reading action shown below the series header block.
/// Rendered on every platform except iPhone on iOS 26.1+, where the system
/// tab bar bottom accessory takes over.
struct SeriesReadingActionButton: View {
  let label: String
  let isResolving: Bool
  let action: () -> Void

  var body: some View {
    ReadingActionButton(
      label: label,
      isResolving: isResolving,
      action: action
    )
  }
}
