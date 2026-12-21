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

  private static let storageKey = "readListRatingFilters"

  /// Each list keeps its own rating filter (the rest of the list filters are shared): a list without
  /// ratings would otherwise open empty after a rated one was filtered.
  static func stored(for readListId: String) -> ComicRatingFilter {
    let all = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
    return all[readListId].flatMap(ComicRatingFilter.init(rawValue:)) ?? .all
  }

  static func store(_ filter: ComicRatingFilter, for readListId: String) {
    var all = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
    all[readListId] = filter == .all ? nil : filter.rawValue
    UserDefaults.standard.set(all, forKey: storageKey)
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
