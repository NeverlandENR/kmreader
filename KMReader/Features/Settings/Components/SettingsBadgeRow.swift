//
// SettingsBadgeRow.swift
//
//

import SwiftUI

/// Settings entry row with an Apple Settings-style colored icon badge.
struct SettingsBadgeRow: View {
  let title: String
  let icon: String
  let color: Color
  var subtitle: String? = nil
  var badge: String? = nil
  var badgeColor: Color? = nil

  private var titleText: some View {
    Text(title)
      .modifier(SelectedRowForegroundModifier())
  }

  private var iconBadge: some View {
    Image(systemName: icon)
      .font(.footnote)
      .fontWeight(.semibold)
      .foregroundStyle(.white)
      .frame(width: 29, height: 29)
      .background(color, in: RoundedRectangle(cornerRadius: 6.5, style: .continuous))
  }

  var body: some View {
    HStack {
      #if os(macOS)
        // Outside a Label: the system restyles a sidebar label's icon on a selected row, washing out its color.
        iconBadge
          .drawingGroup()
        titleText
      #else
        Label {
          titleText
        } icon: {
          iconBadge
        }
      #endif
      Spacer()
      if let subtitle {
        Text(subtitle)
          .foregroundColor(.secondary)
          .lineLimit(1)
      }
      if let badge {
        HStack(spacing: 4) {
          if let badgeColor {
            Circle()
              .fill(badgeColor)
              .frame(width: 8, height: 8)
          }
          Text(badge)
            .font(.caption)
            .foregroundColor(badgeColor ?? .secondary)
            .fontWeight(.semibold)
        }
      }
    }
  }
}
