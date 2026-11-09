//
//  GalleryWall.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics

// Where one picture frame hangs on a slide: its middle, its width and a small tilt, in the Figma wall size.
nonisolated struct GalleryFrameSlot: Equatable, Sendable {
    let center: CGPoint
    let width: CGFloat
    let degrees: Double
}

// Where the frames hang on each slide. The first slide has the tree and the window, so it has its own four spots; every later slide uses the same five.
nonisolated enum GalleryWall {
    static let size = CGSize(width: 1561, height: 1090)

    // A frame is a little wider than it is tall.
    static let frameAspect: CGFloat = 314.0 / 418.0

    static let first: [GalleryFrameSlot] = [
        GalleryFrameSlot(center: CGPoint(x: 809, y: 228), width: 428, degrees: -2.37),
        GalleryFrameSlot(center: CGPoint(x: 1307, y: 294), width: 424, degrees: 1.49),
        GalleryFrameSlot(center: CGPoint(x: 741, y: 591), width: 420, degrees: 0.57),
        GalleryFrameSlot(center: CGPoint(x: 1236, y: 672), width: 426, degrees: -2.06),
    ]

    static let later: [GalleryFrameSlot] = [
        GalleryFrameSlot(center: CGPoint(x: 271, y: 229), width: 418, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 786, y: 298), width: 418, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1301, y: 201), width: 418, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 433, y: 650), width: 418, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1025, y: 679), width: 418, degrees: 0),
    ]

    static func slots(onSlide slide: Int) -> [GalleryFrameSlot] {
        slide == 0 ? first : later
    }
}
