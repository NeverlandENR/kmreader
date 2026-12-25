//
// ProminentButtonForegroundModifier.swift
//
//

import SwiftUI

/// Label color of a prominent button. macOS drops the button's tint while its window is
/// inactive, so the color paired with the tint would vanish against the gray that replaces it.
struct ProminentButtonForegroundModifier: ViewModifier {
  #if os(macOS)
    @Environment(\.appearsActive) private var appearsActive
  #endif

  func body(content: Content) -> some View {
    #if os(macOS)
      content.foregroundStyle(appearsActive ? Color.prominentButtonForeground : Color.primary)
    #else
      content.foregroundStyle(Color.prominentButtonForeground)
    #endif
  }
}
