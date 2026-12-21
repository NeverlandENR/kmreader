//
// ReadListImageInfo.swift
//
//

import Foundation

/// One of a read list's images, from `/api/v1/readlists/{id}/thumbnails`.
nonisolated struct ReadListImageInfo: Decodable, Sendable {
  let id: String
  let selected: Bool
  let width: Int?
  let height: Int?

  /// Banner art is clearly wider than tall (the Comics bot makes 16:9).
  var isBanner: Bool {
    guard let width, let height, height > 0 else { return false }
    return Double(width) / Double(height) > 1.3
  }
}
