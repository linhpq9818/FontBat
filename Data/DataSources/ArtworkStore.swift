import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

struct WallpaperCrop: Hashable, Sendable {
    var zoom = 1.0
    var horizontal = 0.0
    var vertical = 0.0
    var ratio = 0.5
    var original = true

    func rectangle(width: Double, height: Double) -> CGRect {
        if original { return CGRect(x: 0, y: 0, width: width, height: height) }
        let cropWidth = min(width, height * ratio) / zoom
        let cropHeight = cropWidth / ratio
        return CGRect(
            x: (width - cropWidth) * (horizontal + 1) / 2,
            y: (height - cropHeight) * (vertical + 1) / 2,
            width: cropWidth, height: cropHeight
        ).integral
    }
}

actor ArtworkStore {
    private let cache = NSCache<NSObject, UIImage>()

    init() {
        cache.totalCostLimit = 24 * 1024 * 1024
        cache.countLimit = 96
    }

    private func source(_ name: String) throws -> URL {
        guard let url = Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "Artwork") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return url
    }

    func preview(_ name: String, pixels: Int?) throws -> UIImage {
        try Task.checkCancellation()
        let key = "\(name)-\(pixels ?? 0)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let sourceURL = try source(name)
        guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let decoded: CGImage?
        if let pixels {
            decoded = Self.thumbnail(source, pixels: pixels)
        } else {
            decoded = CGImageSourceCreateImageAtIndex(
                source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        }
        guard let decoded else { throw CocoaError(.fileReadCorruptFile) }
        let image = UIImage(cgImage: decoded)
        let cost = decoded.bytesPerRow * decoded.height
        if cost <= cache.totalCostLimit { cache.setObject(image, forKey: key, cost: cost) }
        return image
    }

    func widgetImage(_ data: Data) throws -> UIImage {
        try Task.checkCancellation()
        let key = data as NSData
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = UIImage(data: data)?.preparingForDisplay(), let pixels = image.cgImage else {
            throw CocoaError(.fileReadCorruptFile)
        }
        cache.setObject(image, forKey: key, cost: data.count + pixels.bytesPerRow * pixels.height)
        return image
    }

    private static func thumbnail(_ source: CGImageSource, pixels: Int) -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(
            source, 0,
            [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: pixels,
                kCGImageSourceShouldCacheImmediately: true,
            ] as CFDictionary)
    }

    func thumbnailData(_ data: Data, pixels: Int, quality: CGFloat) throws -> Data {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let image = Self.thumbnail(source, pixels: pixels),
            let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: quality)
        else { throw CocoaError(.fileReadCorruptFile) }
        return jpeg
    }

    func export(_ name: String, crop: WallpaperCrop? = nil) throws -> URL {
        let url = try source(name)
        guard let crop, !crop.original else { return url }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
            let result = image.cropping(
                to: crop.rectangle(width: Double(image.width), height: Double(image.height)))
        else { throw CocoaError(.fileReadCorruptFile) }
        let output = FileManager.default.temporaryDirectory.appendingPathComponent(
            "FontBat-" + UUID().uuidString + ".png")
        guard
            let destination = CGImageDestinationCreateWithURL(
                output as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(destination, result, nil)
        guard CGImageDestinationFinalize(destination) else {
            try? FileManager.default.removeItem(at: output)
            throw CocoaError(.fileWriteUnknown)
        }
        return output
    }

    func discardCrops(_ files: [URL]) {
        let directory = FileManager.default.temporaryDirectory.standardizedFileURL
        for url in files
        where url.deletingLastPathComponent().standardizedFileURL == directory
            && url.lastPathComponent.hasPrefix("FontBat-")
        {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func save(_ files: [URL]) async throws {
        defer { discardCrops(files) }
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw CocoaError(.fileWriteNoPermission) }
        try await PHPhotoLibrary.shared().performChanges {
            for file in files {
                PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: file)
            }
        }
    }
}
