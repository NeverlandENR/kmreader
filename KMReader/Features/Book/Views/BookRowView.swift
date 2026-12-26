//
// BookRowView.swift
//
//

import SwiftUI

struct BookRowView: View {
  let item: BookDisplayItem
  var onReadBook: ((Bool) -> Void)?
  var onMutationCompleted: (() -> Void)? = nil
  var onDeleteRequested: (() -> Void)? = nil
  var showSeriesTitle: Bool = false
  var showSeriesNavigation: Bool = true
  /// Selection mode hides the menu: the row's only interaction is toggling.
  var showsEllipsis: Bool = true
  /// The comic reading continues with: its row is highlighted.
  var isNext: Bool = false

  @AppStorage("thumbnailBlurUnreadCovers") private var thumbnailBlurUnreadCovers: Bool = false

  @State private var showReadListPicker = false
  @State private var showEditSheet = false
  @State private var showDeleteLocalConfirmation = false

  var shouldShowSeriesTitle: Bool {
    return showSeriesTitle && !item.seriesTitle.isEmpty && !item.isGuide
      && !ComicTitleLine.names(series: item.seriesTitle, in: item.metaTitle)
  }

  private var titleLine: String {
    if item.isGuide { return ComicTitleLine.guideHeading(item.metaTitle) }
    return ComicTitleLine.text(
      number: item.metaNumber, title: item.metaTitle, isGuide: false, numberPrefix: "#")
  }

  var bookTitleLineLimit: Int {
    (shouldShowSeriesTitle || item.oneshot) ? 1 : 2
  }

  private var coverBlurRadius: CGFloat {
    thumbnailBlurUnreadCovers && item.isUnread ? CoverBlurStyle.unreadRadius : 0
  }

  var body: some View {
    HStack(spacing: 12) {
      Button {
        onReadBook?(false)
      } label: {
        ThumbnailImage(
          id: item.bookId,
          type: .book,
          contentBlurRadius: coverBlurRadius,
          width: 60
        )
      }.adaptiveButtonStyle(.plain)

      VStack(alignment: .leading, spacing: 4) {
        Button {
          onReadBook?(false)
        } label: {
          VStack(alignment: .leading, spacing: 4) {
            if item.oneshot {
              Label(item.oneshotLine, systemImage: ContentIcon.oneshot)
                .labelStyle(.compact)
                .font(.footnote)
                .foregroundColor(.secondary)
                .lineLimit(1)
            } else if shouldShowSeriesTitle {
              Text(item.seriesTitle)
                .font(.footnote)
                .foregroundColor(.secondary)
                .lineLimit(1)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
              if let rating = ComicRating(tags: item.book.metadata.tags) {
                ComicRatingBadge(rating: rating)
              }
              Text(titleLine)
                .foregroundColor(item.isCompleted ? .secondary : .primary)
                .lineLimit(bookTitleLineLimit)
            }
          }
        }.adaptiveButtonStyle(.plain)

        HStack {
          statusLine
            .font(.caption)
            .foregroundColor(.secondary)
            .lineLimit(1)

          Spacer()

          if let icon = item.downloadStatus.displayIcon {
            DownloadStatusIcon(
              systemName: icon, spinning: item.downloadStatus.isPending,
              color: item.downloadStatus.displayColor, bookId: item.bookId)
          }
          if showsEllipsis {
            EllipsisMenuButton {
              BookContextMenu(
                book: item.book,
                downloadStatus: item.downloadStatus,
                onReadBook: onReadBook,
                onShowReadListPicker: {
                  #if os(macOS)
                    // Present in a standalone window: a view-attached sheet
                    // triggered from an NSMenu action can wedge the app on
                    // macOS 15.
                    PickerWindowOpener.shared.open(.readList(bookId: item.bookId))
                  #else
                    showReadListPicker = true
                  #endif
                },
                onDeleteRequested: onDeleteRequested,
                onDeleteLocalRequested: {
                  showDeleteLocalConfirmation = true
                },
                onEditRequested: {
                  showEditSheet = true
                },
                onMutationCompleted: onMutationCompleted,
                showSeriesNavigation: showSeriesNavigation
              )
              .id(item.bookId)
            }
          }
        }
      }
    }
    .padding(.vertical, 4)
    .padding(.horizontal, 8)
    .background {
      if isNext {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .fill(Color.accentColor.opacity(0.1))
      }
    }
    // The highlight reaches past the row, so covers stay aligned whether or not they have it.
    .padding(.vertical, -4)
    .padding(.horizontal, -8)
    #if !os(tvOS)
      .contentShape(Rectangle())
      // The whole row opens the comic; the menu keeps its own taps, and selection mode turns hit testing off.
      .onTapGesture { onReadBook?(false) }
    #endif
    .sheet(isPresented: $showReadListPicker) {
      ReadListPickerSheet(
        bookIds: [item.bookId],
        onSelect: { readListId in
          addToReadList(readListId: readListId)
        }
      )
    }
    .sheet(isPresented: $showEditSheet) {
      BookEditSheet(book: item.book)
    }
    .alert(String(localized: "Delete from Device"), isPresented: $showDeleteLocalConfirmation) {
      Button(String(localized: "Cancel"), role: .cancel) {}
      Button(String(localized: "Delete"), role: .destructive) {
        Task {
          do {
            try await LocalBookOrganizer.deleteBook(bookId: item.bookId)
            onMutationCompleted?()
          } catch {
            ErrorManager.shared.alert(error: error)
          }
        }
      }
    } message: {
      Text(String(localized: "This will delete the book file and its reading progress from this device."))
    }

  }

  /// One fact per row: what is wrong with the file, else how far it is read, else how long it is.
  @ViewBuilder
  private var statusLine: some View {
    if item.isUnavailable {
      Text("Unavailable")
        .foregroundColor(.red)
    } else if item.media.statusValue != .ready {
      Text(item.media.statusValue.label)
        .foregroundColor(item.media.statusValue.color)
    } else if item.isCompleted {
      HStack(spacing: 4) {
        Image(systemName: ReadStatus.read.icon)
          .foregroundColor(.green)
        if let completedLastReadText = item.completedLastReadText {
          Text(completedLastReadText)
        }
      }
    } else if let progressPage = item.progressPage {
      Text("Page \(progressPage) of \(item.mediaPagesCount)")
        .foregroundColor(.orange)
    } else {
      if isNext {
        Text("Up next")
          .foregroundColor(.primary)
      } else {
        Text("\(item.mediaPagesCount) pages")
      }
    }
  }

  private func addToReadList(readListId: String) {
    Task {
      do {
        try await ReadListService.addBooksToReadList(
          readListId: readListId,
          bookIds: [item.bookId]
        )
        ErrorManager.shared.notify(
          message: String(localized: "notification.book.booksAddedToReadList"))
        onMutationCompleted?()
      } catch {
        ErrorManager.shared.alert(error: error)
      }
    }
  }

}
