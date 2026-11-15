//
//  GalleryThumbnails.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import ImageIO
import UIKit

// Fetches painting pictures when they are needed and keeps the small ones, so scrolling stays smooth.
@MainActor
final class GalleryThumbnails {
    private let repository: any GalleryRepository
    private let cache = NSCache<NSString, UIImage>()

    init(repository: any GalleryRepository, memoryLimit: Int = 96 * 1024 * 1024) {
        self.repository = repository
        cache.totalCostLimit = memoryLimit
    }

    // A picture no bigger than `maxPixels` on its long side, or nil when it cannot be read.
    func image(for id: Painting.ID, maxPixels: Int) async -> UIImage? {
        let key = "\(id.uuidString)-\(maxPixels)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let data = try? await repository.imageData(for: id) else { return nil }
        let image = await Task.detached(priority: .utility) { Self.shrink(data, maxPixels: maxPixels) }.value
        guard let image else { return nil }
        cache.setObject(image, forKey: key, cost: Self.cost(of: image))
        return image
    }

    func forget(_ id: Painting.ID) {
        for pixels in [Self.gridPixels, Self.hallPixels, Self.fullPixels] {
            cache.removeObject(forKey: "\(id.uuidString)-\(pixels)" as NSString)
        }
    }

    static let gridPixels = 480
    static let hallPixels = 384
    static let fullPixels = 2048

    private nonisolated static func cost(of image: UIImage) -> Int {
        Int(image.size.width * image.scale * image.size.height * image.scale * 4)
    }

    private nonisolated static func shrink(_ data: Data, maxPixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceShouldCacheImmediately: true,
                                        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                                        kCGImageSourceCreateThumbnailWithTransform: true]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}
