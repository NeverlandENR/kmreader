//
// ComicRating.swift
//
//

import SwiftUI

/// A reading-chart rating carried as a Komga tag ("rating a+", "rating b", "rating optional"),
/// or "guide" for a reading list's guide pages.
nonisolated enum ComicRating: Int, CaseIterable, Comparable, Sendable {
  case aPlus
  case a
  case b
  case c
  case d
  case optional
  case guide

  init?(tags: [String]?) {
    guard let tags else { return nil }
    let lowered = Set(tags.map { $0.lowercased().trimmingCharacters(in: .whitespaces) })
    if lowered.contains("guide") {
      self = .guide
      return
    }
    // A comic in several rated lists shows its best rating.
    guard let best = ComicRating.allCases.first(where: { lowered.contains($0.tag) }) else { return nil }
    self = best
  }

  /// `tags` without the ones that only carry a chart rating or mark a guide page.
  static func excludingRatings(_ tags: [String]) -> [String] {
    let ratingTags = Set(allCases.map(\.tag))
    return tags.filter { !ratingTags.contains($0.lowercased().trimmingCharacters(in: .whitespaces)) }
  }

  static func < (lhs: ComicRating, rhs: ComicRating) -> Bool {
    lhs.rawValue < rhs.rawValue
  }

  var tag: String {
    switch self {
    case .aPlus: "rating a+"
    case .a: "rating a"
    case .b: "rating b"
    case .c: "rating c"
    case .d: "rating d"
    case .optional: "rating optional"
    case .guide: "guide"
    }
  }

  var label: String {
    switch self {
    case .aPlus: "A+"
    case .a: "A"
    case .b: "B"
    case .c: "C"
    case .d: "D"
    case .optional: "opt"
    case .guide: "Guide"
    }
  }

  /// Same colors as the guide pages the Comics bot draws.
  var color: Color {
    switch self {
    case .aPlus: Color(red: 20 / 255, green: 90 / 255, blue: 30 / 255)
    case .a: Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255)
    case .b: Color(red: 30 / 255, green: 100 / 255, blue: 170 / 255)
    case .c: Color(red: 196 / 255, green: 120 / 255, blue: 0)
    case .d: Color(red: 120 / 255, green: 120 / 255, blue: 120 / 255)
    case .optional: Color(red: 130 / 255, green: 110 / 255, blue: 160 / 255)
    case .guide: Color(red: 60 / 255, green: 60 / 255, blue: 66 / 255)
    }
  }

  /// D and optional comics can be skipped when moving on through a reading list.
  var isSkippable: Bool {
    self == .d || self == .optional
  }
}
