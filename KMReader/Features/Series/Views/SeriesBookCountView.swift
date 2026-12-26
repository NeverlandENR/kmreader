//
// SeriesBookCountView.swift
//
//

import SwiftUI

/// How much of a series is read, as a bar over one line, on the series detail page.
struct SeriesBookCountView: View {
  let series: Series

  @Environment(\.detailHeroCentered) private var heroCentered

  private var readShare: Double {
    guard series.booksCount > 0 else { return 0 }
    return Double(series.booksReadCount) / Double(series.booksCount)
  }

  var body: some View {
    content
      .frame(maxWidth: .infinity, alignment: heroCentered ? .center : .leading)
  }

  @ViewBuilder
  private var content: some View {
    if series.deleted {
      Label("Unavailable", systemImage: "exclamationmark.circle")
        .font(.subheadline)
        .foregroundStyle(.red)
    } else if series.booksReadCount > 0 {
      VStack(alignment: heroCentered ? .center : .leading, spacing: 6) {
        ProgressView(value: readShare)
          .tint(.primary)
          .frame(maxWidth: 220)
        Text(
          String(
            format: String(localized: "readList.continuation.progress"),
            Int64(series.booksReadCount),
            Int64(series.booksCount)
          )
        )
        .font(.subheadline)
      }
    } else {
      Text("\(series.booksCount) books")
        .font(.subheadline)
    }
  }
}
