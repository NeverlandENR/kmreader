//
// ReadListSummaryPreview.swift
//
//

import SwiftUI

/// The first lines of a reading list's description on its banner. A longer one opens whole in a popover,
/// since the banner's height is fixed.
struct ReadListSummaryPreview: View {
  let summary: String

  @State private var shownHeight: CGFloat = 0
  @State private var fullHeight: CGFloat = 0
  @State private var showsFullSummary = false

  private var isCutOff: Bool {
    fullHeight > shownHeight + 1
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(summary)
        .font(.subheadline)
        .lineLimit(3)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { shownHeight = $0 }
        .background(alignment: .top) {
          Text(summary)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { fullHeight = $0 }
            .hidden()
        }

      #if !os(tvOS)
        if isCutOff {
          Button {
            showsFullSummary = true
          } label: {
            Text(String(localized: "More"))
              .font(.subheadline.weight(.semibold))
              .underline()
              .contentShape(Rectangle())
          }
          .adaptiveButtonStyle(.plain)
          .popover(isPresented: $showsFullSummary, arrowEdge: .bottom) {
            ScrollView {
              Text(summary)
                .foregroundStyle(Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .frame(width: 420)
            .frame(maxHeight: 420)
          }
        }
      #endif
    }
  }
}
