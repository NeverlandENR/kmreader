//
// ReadListPart.swift
//
//

import Foundation

/// A stretch of a reading list between two guide pages, like a season of a show. The guide page that opens a
/// part is its first book; "About this list" and other pages before the first heading form the intro.
nonisolated struct ReadListPart: Identifiable, Equatable, Sendable {
  let id: Int
  let title: String
  let bookIds: [String]
  let comicCount: Int
  let readCount: Int

  /// Splits a list's books, in order, at its guide pages. Nil when the list has fewer than two guide headings,
  /// so ordinary lists keep their plain layout.
  static func split(_ books: [Book]) -> [ReadListPart]? {
    var parts: [(title: String, books: [Book])] = []
    for book in books {
      let isGuide = ComicRating(tags: book.metadata.tags) == .guide
      if isGuide, let heading = heading(of: book) {
        parts.append((heading, [book]))
      } else if parts.isEmpty {
        parts.append((String(localized: "Start Here"), [book]))
      } else {
        parts[parts.count - 1].books.append(book)
      }
    }
    let headed = books.filter { ComicRating(tags: $0.metadata.tags) == .guide && heading(of: $0) != nil }
    guard headed.count >= 2 else { return nil }
    return parts.enumerated().map { index, part in
      let comics = part.books.filter { ComicRating(tags: $0.metadata.tags) != .guide }
      return ReadListPart(
        id: index,
        title: part.title,
        bookIds: part.books.map(\.id),
        comicCount: comics.count,
        readCount: comics.filter { $0.readProgress?.completed == true }.count
      )
    }
  }

  /// "Guide: 1. Start" → "1. Start". The list's own "About this list" page and the reading map are no heading.
  private static func heading(of book: Book) -> String? {
    let title = book.metadata.title
    guard title.hasPrefix("Guide: ") else { return nil }
    let heading = String(title.dropFirst("Guide: ".count))
    return heading.lowercased() == "reading map" ? nil : heading
  }
}
