//
// ComicTitleLine.swift
//
//

import Foundation

/// A comic's one-line name. The issue number and the series are added only when the title lacks them,
/// so "Fantastic Four #573" never reads "573 - Fantastic Four #573".
nonisolated enum ComicTitleLine {
  static func text(number: String, title: String, isGuide: Bool, numberPrefix: String = "") -> String {
    if isGuide || number.isEmpty || names(number: number, in: title) { return title }
    return "\(numberPrefix)\(number) - \(title)"
  }

  /// A guide page's heading without "Guide: ", for places that already show the Guide badge.
  static func guideHeading(_ title: String) -> String {
    title.hasPrefix("Guide: ") ? String(title.dropFirst("Guide: ".count)) : title
  }

  /// Whether the title already carries the series name, its trailing "(year)" aside.
  static func names(series: String, in title: String) -> Bool {
    let name = letters(series.replacing(/\s*\(\d{4}\)\s*$/, with: ""))
    return !name.isEmpty && letters(title).hasPrefix(name)
  }

  private static func names(number: String, in title: String) -> Bool {
    guard let range = title.range(of: "#\(number)") else { return false }
    guard range.upperBound < title.endIndex else { return true }
    let next = title[range.upperBound]
    return !next.isNumber && next != "."
  }

  private static func letters(_ text: String) -> String {
    text.lowercased().filter { $0.isLetter || $0.isNumber }
  }
}
