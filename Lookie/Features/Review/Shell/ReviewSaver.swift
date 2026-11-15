//
//  ReviewSaver.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation

// Keeps a finished painting: the picture and the movement stats go to the gallery, the two extra pictures stay on this iPad (a painting without them is still complete), then the backup is told.
struct ReviewSaver {
    enum SaveError: Error, Equatable {
        case imageEncoding
    }

    let gallery: GalleryRepository
    let stats: StatsRepository
    let layers: PaintingLayerStore
    var afterSave: @Sendable () async -> Void = {}
    var encode: @Sendable (CGImage) -> Data? = PNGEncoder.data(from:)

    // Saving the same draft again is safe, so a failed save can simply be tried once more.
    @discardableResult
    func save(_ draft: ReviewDraft) async throws -> Painting {
        let encode = encode
        let (whole, paint, canvas) = (draft.photos.whole, draft.photos.paint, draft.photos.canvas)
        let png = await Task.detached {
            (encode(whole), encode(paint), encode(canvas))
        }.value
        guard let wholePNG = png.0 else { throw SaveError.imageEncoding }

        let painting = draft.painting
        try await gallery.save(painting, png: wholePNG)
        if let stats = draft.stats { try await self.stats.save(stats, for: painting.id) }
        // The two extra pictures only feed the springy sheet on the review page; a painting without them is still complete.
        if let paintPNG = png.1, let canvasPNG = png.2 {
            try? await layers.saveLayers(PaintingLayers(paint: paintPNG, canvas: canvasPNG), for: painting.id)
        }
        await afterSave()
        return painting
    }
}
