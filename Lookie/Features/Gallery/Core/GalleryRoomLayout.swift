//
//  GalleryRoomLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import CoreGraphics
import simd

// Where things sit in the gallery rooms, in metres with y up, as the designer set them in Blender: each room is one slide, 7.2 m wide, side by side along x, and the camera looks straight at the back wall.
nonisolated enum GalleryRoomLayout {
    static let pitch: Float = 7.2

    static let firstAnchors: [SIMD2<Float>] = [[4.0214, 2.8581], [5.2074, 1.1384]]
    static let laterAnchors: [SIMD2<Float>] = [[2.4689, 2.9393], [1.8866, 1.1971], [5.4051, 2.7412], [4.7348, 0.961]]

    static let cameraHeight: Float = 1.7
    static let eyeLift: Float = cameraHeight - 1.4
    static let wallHeight: Float = 6.0
    static let cameraDistance: Float = 6.6
    static let cameraLocalX: Float = 3.6
    static let firstRoomCameraLocalX: Float = 3.25
    static let horizontalFOV: Double = 57.2

    static let frameScale: Float = 1
    static let frameEdge: Float = 0.0332
    static let paperSize = SIMD2<Float>(1.66, 1.0375) * frameScale
    static let frameSize = (SIMD2<Float>(1.66, 1.0375) + SIMD2(repeating: 2 * frameEdge)) * frameScale
    static let galleryScale: Float = 1.271
    static let frameDepth: Float = 0.06474 * frameScale
    static let referenceWallScale: Float = 3.7

    static func wallDepthShare(scale: Float) -> Float {
        min(1, max(0, scale) / referenceWallScale)
    }

    static func cameraHeight(aspect: Float) -> Float {
        guard aspect > 0 else { return cameraHeight }
        let halfTall = cameraDistance * Float(tan(horizontalFOV * .pi / 360)) / aspect
        return min(cameraHeight, wallHeight - 0.02 - halfTall)
    }

    static func roomSlot(place: Int) -> (room: Int, slot: Int) {
        let first = GallerySlides.firstCapacity
        guard place >= first else { return (0, max(place, 0)) }
        let later = place - first
        return (1 + later / GallerySlides.laterCapacity, later % GallerySlides.laterCapacity)
    }

    static func hangPoint(place: Int) -> SIMD3<Float> {
        let (room, slot) = roomSlot(place: place)
        let spot = room == 0 ? firstAnchors[slot] : laterAnchors[slot]
        return SIMD3(roomX(room) + spot.x, spot.y, 0)
    }

    static func roomX(_ room: Int) -> Float { pitch * Float(max(room, 0)) }

    static func cameraX(room: Int) -> Float { roomX(room) + (room <= 0 ? firstRoomCameraLocalX : cameraLocalX) }

    static func screenFrame(place: Int, cameraX: Float, aspect: Float) -> CGRect {
        let middle = hangPoint(place: place)
        return screenRect(center: [middle.x, middle.y], size: frameSize * galleryScale, cameraX: cameraX, aspect: aspect)
    }

    // The box any rectangle on the wall fills on the screen: its middle and size in metres, seen from `depth` metres away (a little in front of the wall by default).
    static func screenRect(center: SIMD2<Float>, size: SIMD2<Float>, cameraX: Float, aspect: Float,
                           depth: Float = cameraDistance - frameDepth) -> CGRect {
        let halfTan = Float(tan(horizontalFOV * .pi / 360))
        func u(_ x: Float) -> CGFloat { CGFloat(0.5 + (x - cameraX) / depth / halfTan / 2) }
        let height = cameraHeight(aspect: aspect)
        func v(_ y: Float) -> CGFloat { CGFloat(0.5 - (y - height) / depth / (halfTan / aspect) / 2) }
        let left = u(center.x - size.x / 2), right = u(center.x + size.x / 2)
        let top = v(center.y + size.y / 2), bottom = v(center.y - size.y / 2)
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }
}
