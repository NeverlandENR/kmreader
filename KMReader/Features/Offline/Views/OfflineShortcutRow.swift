//
// OfflineShortcutRow.swift
//
//

import SwiftUI

struct OfflineShortcutRow<Accessory: View>: View {
  let title: String
  @ViewBuilder let accessory: Accessory

  var body: some View {
    HStack(spacing: 12) {
      Text(title)
        .font(.headline)

      Spacer()

      accessory

      Image(systemName: "chevron.right")
        .font(.caption)
        .foregroundColor(.secondary)
    }
    .padding(12)
    .background(.thinMaterial)
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .contentShape(Rectangle())
  }
}
