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
    static let frameAspect = FigureFrameShape.aspect

    static let frameWidth: CGFloat = 451.51

    static let first: [GalleryFrameSlot] = [
        GalleryFrameSlot(center: CGPoint(x: 781, y: 238), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1295, y: 326), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 781, y: 644), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1295, y: 732), width: frameWidth, degrees: 0),
    ]

    static let later: [GalleryFrameSlot] = [
        GalleryFrameSlot(center: CGPoint(x: 274, y: 263), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 780, y: 321), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1274, y: 263), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 437, y: 676), width: frameWidth, degrees: 0),
        GalleryFrameSlot(center: CGPoint(x: 1167, y: 699), width: frameWidth, degrees: 0),
    ]

    static func slots(onSlide slide: Int) -> [GalleryFrameSlot] {
        slide == 0 ? first : later
    }
}

// Turns Figma wall points into screen points on any iPad: the art is stretched to the screen, and the frames and signs keep one shared size so they never squash.
nonisolated struct GalleryWallScale: Equatable, Sendable {
    let screen: CGSize

    var x: CGFloat { screen.width / GalleryWall.size.width }
    var y: CGFloat { screen.height / GalleryWall.size.height }
    var uniform: CGFloat { min(x, y) }

    func point(_ figma: CGPoint) -> CGPoint {
        CGPoint(x: figma.x * x, y: figma.y * y)
    }
}
