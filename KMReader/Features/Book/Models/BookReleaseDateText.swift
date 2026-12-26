//
// BookReleaseDateText.swift
//
//

import Foundation

/// A book's release date written out for reading; Komga sends it as "2010-01-11".
nonisolated enum BookReleaseDateText {
  static func text(for releaseDate: String) -> String {
    guard let date = try? Date(releaseDate, strategy: .iso8601.year().month().day()) else { return releaseDate }
    var style = Date.FormatStyle(date: .long, time: .omitted)
    // The date carries no time zone; read and written in the same one, it never shifts a day.
    style.timeZone = .gmt
    return date.formatted(style)
  }
}
