//
// ReadListBannerStore.swift
//
//

import Foundation
import Observation

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// Wide banner art of read lists: the widest image a list has in Komga (the Comics bot uploads a wide one next
/// to the poster). Images are kept on disk by their Komga image id, so new art gets a new file and old art is
/// never shown stale. Lists without a banner answer nil, and the views fall back to a blurred cover.
@MainActor
@Observable
final class ReadListBannerStore {
  static let shared = ReadListBannerStore()

  private(set) var banners: [String: PlatformImage] = [:]
  @ObservationIgnored private var checked: [String: Date] = [:]
  @ObservationIgnored private let logger = AppLogger(.cache)
  /// How long a list's image list stays trusted before Komga is asked again.
  @ObservationIgnored private let recheckInterval: TimeInterval = 600

  func banner(for readListId: String) -> PlatformImage? {
    banners[readListId]
  }

  @ObservationIgnored private var loading: [String: Task<Void, Never>] = [:]

  /// Loads in a task of its own: a view redrawn while the home screen fills in cancels its `.task`,
  /// and that must not cancel the download with it.
  func load(readListId: String) async {
    if let running = loading[readListId] {
      await running.value
      return
    }
    if let last = checked[readListId], Date().timeIntervalSince(last) < recheckInterval { return }
    let task = Task { await fetch(readListId: readListId) }
    loading[readListId] = task
    await task.value
    loading[readListId] = nil
  }

  private func fetch(readListId: String) async {
    checked[readListId] = Date()
    guard !AppConfig.current.isLocal else { return }
    do {
      let images: [ReadListImageInfo] = try await APIClient.shared.request(
        path: "/api/v1/readlists/\(readListId)/thumbnails")
      guard
        let wide = images.filter(\.isBanner).max(by: { ($0.width ?? 0) < ($1.width ?? 0) })
      else {
        banners[readListId] = nil
        return
      }
      let file = Self.directory.appendingPathComponent("\(wide.id).jpg")
      let data: Data
      if let stored = try? Data(contentsOf: file) {
        data = stored
      } else {
        data = try await APIClient.shared.requestData(
          path: "/api/v1/readlists/\(readListId)/thumbnails/\(wide.id)"
        ).data
        try? data.write(to: file, options: .atomic)
      }
      banners[readListId] = PlatformImage(data: data)
    } catch {
      checked[readListId] = nil
      logger.debug("No banner for read list \(readListId): \(error)")
    }
  }

  private static var directory: URL {
    CacheNamespace.directory(for: "ReadListBanners")
  }
}
