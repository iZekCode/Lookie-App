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

    // Where a frame hangs in the first room (the window and aquarium are on its left), and in every room after it: the middle of the frame, x from the left of the room and y from the floor. They follow the old treehouse gallery, with the lower row a little higher now that the camera stands higher.
    static let firstAnchors: [SIMD2<Float>] = [[3.60, 2.94], [5.85, 2.55], [3.60, 1.35], [5.85, 1.07]]
    static let laterAnchors: [SIMD2<Float>] = [[1.26, 2.83], [3.60, 2.57], [5.88, 2.83], [2.20, 1.10], [5.00, 1.10]]

    // The camera stands the same way in every room: its height, how far in front of the back wall, and how wide it sees (a little wider than the designer's 55.1 degrees, which cut the frame at the far right of a room, but not so wide that the first frame of the next room peeks in).
    static let cameraHeight: Float = 1.7
    // How much higher the camera stands than it did when the pages with frames on the wall were laid out (1.4 m); they add it to their frames' heights so those frames sit at the same place on the screen.
    static let eyeLift: Float = cameraHeight - 1.4
    static let wallHeight: Float = 10.0
    static let cameraDistance: Float = 6.6
    static let cameraLocalX: Float = 3.6
    static let horizontalFOV: Double = 57.2

    // The designer's 16:10 frame is 1.7264 by 1.1039 m with paper 1.66 by 1.0375 m (a 0.0332 m wooden edge) and 0.0647 deep, already the size it hangs at.
    static let frameScale: Float = 1
    static let frameEdge: Float = 0.0332
    static let paperSize = SIMD2<Float>(1.66, 1.0375) * frameScale
    static let frameSize = (SIMD2<Float>(1.66, 1.0375) + SIMD2(repeating: 2 * frameEdge)) * frameScale
    // The frames hung in the gallery rooms are this many times the designer's size; the frames on the wall of the other pages have their own scale.
    static let galleryScale: Float = 1.15
    // How far the frame sticks out of the wall.
    static let frameDepth: Float = 0.06474 * frameScale
    // The review page's frame is the look every wall page copies: its wooden edge is this many times the designer's size and sticks out the designer's depth, so it reads as a thin, flat frame.
    static let referenceWallScale: Float = 3.7

    // A wall frame smaller than the review one keeps the review frame's shape: its depth shrinks in the same ratio as its size, so a small frame is not deep and its sides do not show as dark and light strips. 1 means the designer's full depth.
    static func wallDepthShare(scale: Float) -> Float {
        min(1, max(0, scale) / referenceWallScale)
    }

    // On a squarer iPad the view is taller, and from the usual height its top edge would show above the wall as a black strip, so the camera comes down just enough to keep the top of the view on the wall.
    static func cameraHeight(aspect: Float) -> Float {
        guard aspect > 0 else { return cameraHeight }
        let halfTall = cameraDistance * Float(tan(horizontalFOV * .pi / 360)) / aspect
        return min(cameraHeight, wallHeight - 0.02 - halfTall)
    }

    // The middle of the frame for a place in the painting row.
    static func hangPoint(place: Int) -> SIMD3<Float> {
        let first = GallerySlides.firstCapacity
        guard place >= first else {
            let spot = firstAnchors[max(place, 0)]
            return SIMD3(spot.x, spot.y, 0)
        }
        let later = place - first
        let room = 1 + later / GallerySlides.laterCapacity
        let spot = laterAnchors[later % GallerySlides.laterCapacity]
        return SIMD3(pitch * Float(room) + spot.x, spot.y, 0)
    }

    // The left side of a room, where it joins the one before it.
    static func roomX(_ room: Int) -> Float { pitch * Float(max(room, 0)) }

    static func cameraX(room: Int) -> Float { roomX(room) + cameraLocalX }

    // The box a frame fills on the screen in view UV (0 to 1, y down) while the camera stands at `cameraX`, for a screen with this width over height.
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
