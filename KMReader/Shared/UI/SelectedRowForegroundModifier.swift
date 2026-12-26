//
// SelectedRowForegroundModifier.swift
//
//

import SwiftUI

/// Text color of a sidebar row. A focused macOS list fills the selected row with the accent color,
/// which is white in dark mode, while the system keeps the row's text white as well. Apply it to the
/// text or icon itself: around the whole row it has no effect.
struct SelectedRowForegroundModifier: ViewModifier {
  #if os(macOS)
    @Environment(\.backgroundProminence) private var backgroundProminence
  #endif

  func body(content: Content) -> some View {
    #if os(macOS)
      if backgroundProminence == .increased {
        content.foregroundStyle(Color.prominentButtonForeground)
      } else {
        content
      }
    #else
      content
    #endif
  }
}
