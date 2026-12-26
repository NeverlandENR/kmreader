//
// DetailWideLayoutView.swift
//
//

import SwiftUI

/// Wide detail layout (iPad regular width, macOS wide windows): the left
/// rail carries identity and about-info, the right column flows list
/// content. Rail and column scroll independently so the rail never scrolls
/// away with the list.
struct DetailWideLayoutView<Rail: View, Column: View>: View {
  let availableWidth: CGFloat
  /// The row the right column shows, for a column whose list is its scroll target layout. Setting it
  /// keeps that row in place while the rows around it load and settle their heights.
  var columnScrollTarget: Binding<String?> = .constant(nil)
  @ViewBuilder let rail: (CGFloat) -> Rail
  @ViewBuilder let column: Column

  /// Rail takes the smaller golden-ratio slice of the detail column
  /// (width / φ² ≈ 38.2%), floored so narrow columns stay usable.
  private var railWidth: CGFloat {
    max(availableWidth * 0.382, 340)
  }

  private let leadingMargin: CGFloat = 24
  private let trailingMargin: CGFloat = 24
  private let columnSpacing: CGFloat = 28
  /// Glass chips render their rim highlight only with a few points of room
  /// outside the capsule; flush against the rail's scroll bounds the rim is
  /// clipped away. The rail reaches this far into the column spacing.
  private let railEffectMargin: CGFloat = 12

  // The margins live inside the scroll views, which touch: each draws its own
  // piece of the top bar's background, and a gap between them would show there.
  var body: some View {
    HStack(alignment: .top, spacing: 0) {
      ScrollView {
        rail(railWidth)
          .padding(.vertical)
      }
      .scrollIndicators(.hidden)
      .contentMargins(.leading, leadingMargin, for: .scrollContent)
      .contentMargins(.trailing, railEffectMargin, for: .scrollContent)
      .frame(width: leadingMargin + railWidth + railEffectMargin)

      ScrollView {
        column
          .padding(.vertical)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .scrollPosition(id: columnScrollTarget, anchor: .center)
      .contentMargins(.leading, columnSpacing - railEffectMargin, for: .scrollContent)
      .contentMargins(.trailing, trailingMargin, for: .scrollContent)
    }
  }
}
