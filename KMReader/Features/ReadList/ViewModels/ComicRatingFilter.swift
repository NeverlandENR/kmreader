//
// ComicRatingFilter.swift
//
//

import Foundation

/// Narrows a reading list to the comics a chart rates highly. Guide pages always stay.
nonisolated enum ComicRatingFilter: String, CaseIterable, Identifiable, Sendable {
  case all
  case throughB
  case onlyA

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .all: String(localized: "All Ratings")
    case .throughB: String(localized: "A+ to B")
    case .onlyA: String(localized: "A+ and A")
    }
  }

  var isActive: Bool {
    self != .all
  }

  /// The Komga tags a book needs one of; nil when nothing is filtered.
  var tags: [String]? {
    let kept: [ComicRating]
    switch self {
    case .all: return nil
    case .throughB: kept = [.aPlus, .a, .b, .guide]
    case .onlyA: kept = [.aPlus, .a, .guide]
    }
    return kept.map(\.tag)
  }
}
