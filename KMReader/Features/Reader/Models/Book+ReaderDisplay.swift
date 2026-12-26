//
// Book+ReaderDisplay.swift
//

import Foundation

extension Book {
  var readerChapterTitle: String {
    if oneshot {
      return metadata.title
    }
    return ComicTitleLine.text(
      number: metadata.number, title: metadata.title,
      isGuide: ComicRating(tags: metadata.tags) == .guide, numberPrefix: "#")
  }

  var readerChapterDetail: String {
    "\(media.pagesCount) pages • \(size)"
  }
}
