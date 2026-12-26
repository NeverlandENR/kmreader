//
// ReadingActionButton.swift
//
//

import SwiftUI

/// Prominent capsule reading action for detail pages: one line naming what it
/// opens, with an optional resolving spinner.
struct ReadingActionButton: View {
  let label: String
  var isResolving: Bool = false
  let action: () -> Void

  @Environment(\.detailHeroCentered) private var heroCentered

  var body: some View {
    Button(action: action) {
      HStack(spacing: 10) {
        Image(systemName: "play.fill")
          .font(.callout)

        Text(label)
          .font(.headline)
          .lineLimit(1)
          .contentTransition(.opacity)

        if isResolving {
          ProgressView()
            .controlSize(.small)
            #if !os(tvOS)
              .tint(Color.prominentButtonForeground)
            #endif
            .padding(.leading, 4)
        }
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 4)
    }
    .adaptiveButtonStyle(.borderedProminent)
    .frame(maxWidth: .infinity, alignment: heroCentered ? .center : .leading)
  }
}
