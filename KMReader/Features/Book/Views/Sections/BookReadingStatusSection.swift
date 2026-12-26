//
// BookReadingStatusSection.swift
//
//

import SwiftUI

/// How far a book is read, said once: a bar while it is in progress, over one line. A file that
/// cannot be read says why instead.
struct BookReadingStatusSection: View {
  let book: Book
  let downloadStatus: DownloadStatus?
  let protectionSources: [OfflineProtectionSource]

  @Environment(\.detailHeroCentered) private var heroCentered

  private var readShare: Double {
    guard let page = book.readProgress?.page, book.media.pagesCount > 0 else { return 0 }
    return min(max(Double(page) / Double(book.media.pagesCount), 0), 1)
  }

  private var lastReadText: String? {
    book.readProgress?.readDate.formatted(.relative(presentation: .named))
  }

  private var statusText: String {
    let pages = book.media.pagesCount
    let pagesText = String(localized: "\(pages) pages")
    guard let progress = book.readProgress, let lastReadText else {
      return pagesText
    }
    if book.isCompleted {
      return String(localized: "\(pagesText), finished \(lastReadText)")
    }
    return String(localized: "Page \(progress.page) of \(pages), last read \(lastReadText)")
  }

  var body: some View {
    VStack(alignment: heroCentered ? .center : .leading, spacing: 6) {
      if book.deleted {
        Label("Unavailable", systemImage: "exclamationmark.circle")
          .font(.subheadline)
          .foregroundStyle(.red)
      } else if book.media.statusValue != .ready {
        Label(book.media.statusValue.label, systemImage: book.media.statusValue.icon)
          .font(.subheadline)
          .foregroundStyle(book.media.statusValue.detailColor)
      } else {
        if book.isInProgress {
          ProgressView(value: readShare)
            .tint(.primary)
            .frame(maxWidth: 220)
        }
        Text(statusText)
          .font(.subheadline)
      }

      if let downloadStatus, let icon = downloadStatus.displayIcon {
        OfflineProtectionStatusChip(
          label: downloadStatus.displayLabel,
          systemImage: icon,
          spinning: downloadStatus.isPending,
          color: downloadStatus.displayColor,
          sources: protectionSources
        )
      }
    }
    .frame(maxWidth: .infinity, alignment: heroCentered ? .center : .leading)
  }
}
