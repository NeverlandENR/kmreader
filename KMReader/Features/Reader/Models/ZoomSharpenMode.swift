//
// ZoomSharpenMode.swift
//
//

import Foundation

/// Sharpening of the part of a page that is zoomed in on, with a Real-ESRGAN model on the Neural Engine.
nonisolated enum ZoomSharpenMode: String, CaseIterable, Identifiable, Sendable {
  case off
  case fast
  case detailed

  static let storageKey = "zoomSharpenMode"
  static let defaultMode: ZoomSharpenMode = .fast

  var id: String { rawValue }

  var displayName: String {
    switch self {
    case .off: String(localized: "Off")
    case .fast: String(localized: "Fast")
    case .detailed: String(localized: "Detailed")
    }
  }

  /// The compiled model in the app's resources; added by misc/plus.sh.
  var modelName: String? {
    switch self {
    case .off: nil
    case .fast: "RealESRGAN_x4plus_anime_6B"
    case .detailed: "RealESRGAN_x4plus"
    }
  }

  static var current: ZoomSharpenMode {
    UserDefaults.standard.string(forKey: storageKey).flatMap(ZoomSharpenMode.init(rawValue:)) ?? defaultMode
  }
}
