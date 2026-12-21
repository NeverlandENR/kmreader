//
// ZoomSharpener.swift
//
//

import CoreGraphics
import CoreImage
import CoreML
import Foundation

/// Sharpens the zoomed-in part of a page: the region is cut into 256-pixel tiles (with a margin each side so
/// seams don't show), each runs through a 4x Real-ESRGAN model, and the tile cores are stitched back.
/// Zoomed in less than 2x, the region is halved first, so the result is 2x for a quarter of the work.
actor ZoomSharpener {
  static let shared = ZoomSharpener()

  static let tileSize = 256
  private static let margin = 12
  private static let modelScale = 4
  /// Bounds the work for one region (in pixels after the halving): about 30 tiles.
  private static let maxRegionSide = 1400

  private var models: [String: MLModel] = [:]
  private let context = CIContext(options: [.cacheIntermediates: false])
  private let logger = AppLogger(.reader)

  /// The region of `image` (pixels, top-left origin) sharpened for showing at `density` screen pixels per
  /// image pixel; nil when the model is missing, the work was cancelled, or nothing came out.
  func sharpen(_ image: CGImage, region: CGRect, density: CGFloat, mode: ZoomSharpenMode) async -> CGImage? {
    guard let name = mode.modelName, let model = model(named: name) else { return nil }
    let prescale = min(max(density / CGFloat(Self.modelScale), 0.5), 1)
    guard let source = image.cropping(to: region.integral), let input = scaled(source, by: prescale) else {
      return nil
    }
    guard input.width <= Self.maxRegionSide, input.height <= Self.maxRegionSide else {
      logger.debug("zoom sharpen: region \(input.width)x\(input.height) too big, skipped")
      return nil
    }
    let started = Date()
    let output = run(model, on: input)
    if let output {
      let ms = Int(Date().timeIntervalSince(started) * 1000)
      logger.debug("zoom sharpen: \(input.width)x\(input.height) → \(output.width)x\(output.height) in \(ms) ms")
    }
    return output
  }

  private func model(named name: String) -> MLModel? {
    if let model = models[name] { return model }
    guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc") else {
      logger.warning("zoom sharpen: model \(name) is not in the app")
      return nil
    }
    let configuration = MLModelConfiguration()
    configuration.computeUnits = .all
    guard let model = try? MLModel(contentsOf: url, configuration: configuration) else {
      logger.warning("zoom sharpen: model \(name) did not load")
      return nil
    }
    models[name] = model
    return model
  }

  private func scaled(_ image: CGImage, by factor: CGFloat) -> CGImage? {
    guard factor < 0.999 else { return image }
    let width = max(Int((CGFloat(image.width) * factor).rounded()), 1)
    let height = max(Int((CGFloat(image.height) * factor).rounded()), 1)
    guard let canvas = Self.canvas(width: width, height: height) else { return nil }
    canvas.interpolationQuality = .high
    canvas.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return canvas.makeImage()
  }

  private func run(_ model: MLModel, on image: CGImage) -> CGImage? {
    let tile = Self.tileSize
    let margin = Self.margin
    let core = tile - 2 * margin
    let scale = Self.modelScale
    let width = image.width
    let height = image.height
    guard
      let constraint = model.modelDescription.inputDescriptionsByName["input"]?.imageConstraint,
      let result = Self.canvas(width: width * scale, height: height * scale)
    else { return nil }

    // Tiles nearest the middle first: if a new zoom cancels the work, nothing is half done there.
    var origins: [(x: Int, y: Int)] = []
    for y in stride(from: 0, to: height, by: core) {
      for x in stride(from: 0, to: width, by: core) {
        origins.append((x, y))
      }
    }
    let middle = (x: width / 2, y: height / 2)
    origins.sort {
      abs($0.x + core / 2 - middle.x) + abs($0.y + core / 2 - middle.y)
        < abs($1.x + core / 2 - middle.x) + abs($1.y + core / 2 - middle.y)
    }
    for (coreX, coreY) in origins {
      if Task.isCancelled { return nil }
      let coreWidth = min(core, width - coreX)
      let coreHeight = min(core, height - coreY)
      // The tile around the core, kept inside the image where the image is big enough.
      let tileX = max(0, min(coreX - margin, width - tile))
      let tileY = max(0, min(coreY - margin, height - tile))
      guard let input = Self.tileImage(image, x: tileX, y: tileY, size: tile),
        let feature = try? MLFeatureValue(cgImage: input, constraint: constraint, options: nil),
        let provider = try? MLDictionaryFeatureProvider(dictionary: ["input": feature]),
        let prediction = try? model.prediction(from: provider),
        let buffer = prediction.featureValue(for: "output")?.imageBufferValue,
        let upscaled = context.createCGImage(CIImage(cvPixelBuffer: buffer), from: CIImage(cvPixelBuffer: buffer).extent),
        let piece = upscaled.cropping(
          to: CGRect(
            x: (coreX - tileX) * scale, y: (coreY - tileY) * scale,
            width: coreWidth * scale, height: coreHeight * scale))
      else { return nil }
      result.draw(
        piece,
        in: CGRect(
          x: coreX * scale, y: (height - coreY - coreHeight) * scale,
          width: coreWidth * scale, height: coreHeight * scale))
    }
    return result.makeImage()
  }

  /// A `size`-square tile of `image` from (`x`, `y`), top-left origin; past the image's edge stays black.
  private static func tileImage(_ image: CGImage, x: Int, y: Int, size: Int) -> CGImage? {
    guard let canvas = canvas(width: size, height: size) else { return nil }
    canvas.setFillColor(CGColor(gray: 0, alpha: 1))
    canvas.fill(CGRect(x: 0, y: 0, width: size, height: size))
    // Drawing is bottom-left origin: the tile's top edge sits at `size`.
    canvas.draw(
      image,
      in: CGRect(x: -x, y: size - (image.height - y), width: image.width, height: image.height))
    return canvas.makeImage()
  }

  private static func canvas(width: Int, height: Int) -> CGContext? {
    CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
  }
}
