//
// SidebarItemLabel.swift
//
//

import SwiftUI

struct SidebarItemLabel: View {
  let title: String
  let systemImage: String?

  init(title: String, systemImage: String? = nil) {
    self.title = title
    self.systemImage = systemImage
  }

  private var titleText: some View {
    Text(title)
      .lineLimit(1)
      .modifier(SelectedRowForegroundModifier())
  }

  var body: some View {
    HStack {
      if let systemImage {
        Label {
          titleText
        } icon: {
          Image(systemName: systemImage)
            .modifier(SelectedRowForegroundModifier())
        }
      } else {
        titleText
      }
      Spacer()
    }
  }
}
