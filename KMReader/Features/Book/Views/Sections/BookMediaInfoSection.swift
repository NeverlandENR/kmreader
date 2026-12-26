//
// BookMediaInfoSection.swift
//
//

import SwiftUI

/// File details of book/oneshot detail pages (media type, file size, path), folded away until asked
/// for. The media comment warning, when present, always shows.
struct BookMediaInfoSection: View {
  let book: Book

  @State private var showsDetails = false

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let comment = book.media.localizedComment {
        Label {
          Text(comment)
            .foregroundColor(.red)
            .textSelectionIfAvailable()
        } icon: {
          Image(systemName: AppIcon.loadError)
            .foregroundColor(.orange)
        }
        .font(.caption)
      }

      Button {
        withAnimation(.appCurve()) { showsDetails.toggle() }
      } label: {
        HStack(spacing: 6) {
          Image(systemName: "chevron.right")
            .font(.caption.weight(.semibold))
            .rotationEffect(.degrees(showsDetails ? 90 : 0))
          Text("File Details")
            .font(.headline)
        }
        .contentShape(Rectangle())
      }
      .adaptiveButtonStyle(.plain)
      .accessibilityValue(showsDetails ? Text("Expanded") : Text("Collapsed"))

      if showsDetails {
        VStack(alignment: .leading, spacing: 6) {
          DetailMetadataRow(
            systemImage: "doc.text.magnifyingglass",
            text: Text(book.media.mediaType.uppercased())
          )
          DetailMetadataRow(
            systemImage: "internaldrive",
            text: Text(book.size)
          )
          DetailMetadataRow(
            systemImage: "folder",
            text: Text(book.url)
          )
        }
        .transition(.opacity)
      }
    }
  }
}
