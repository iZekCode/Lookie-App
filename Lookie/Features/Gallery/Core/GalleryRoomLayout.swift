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

    // Where a frame hangs in the first room (the window and aquarium are on its left, so it has two) and in every room after it (four): the middle of the frame, x from the left of the room and y from the floor, in the order the designer's slots are named (Slot_R1_00, Slot_R1_01, Slot_R2_00 to Slot_R2_03 in handoff_slots_and_cameras.json). The frames themselves are inside the room files; these numbers only tell the touch and the camera hands where they are. In Room_01 the designer's frames sit 0.122 m right of and 0.240 and 0.184 m below their slots (the baked wall was made that way), so those two are the slots plus that; Room_02's sit on their slots.
    static let firstAnchors: [SIMD2<Float>] = [[4.0214, 2.8581], [5.2074, 1.1384]]
    static let laterAnchors: [SIMD2<Float>] = [[2.4689, 2.9393], [1.8866, 1.1971], [5.4051, 2.7412], [4.7348, 0.961]]

    // The camera stands the same way in every room: its height, how far in front of the back wall, and how wide it sees (a little wider than the designer's 55.1 degrees, which cut the frame at the far right of a room, but not so wide that the first frame of the next room peeks in).
    static let cameraHeight: Float = 1.7
    // How much higher the camera stands than it did when the pages with frames on the wall were laid out (1.4 m); they add it to their frames' heights so those frames sit at the same place on the screen.
    static let eyeLift: Float = cameraHeight - 1.4
    static let wallHeight: Float = 6.0
    static let cameraDistance: Float = 6.6
    static let cameraLocalX: Float = 3.6
    // In the first room the camera stands a little left of the middle (the designer's Page_Cam_1 is at 3.25), so a sliver of the left wall shows at the edge.
    static let firstRoomCameraLocalX: Float = 3.25
    static let horizontalFOV: Double = 57.2

    // The designer's 16:10 frame is 1.7264 by 1.1039 m with paper 1.66 by 1.0375 m (a 0.0332 m wooden edge) and 0.0647 deep, already the size it hangs at.
    static let frameScale: Float = 1
    static let frameEdge: Float = 0.0332
    static let paperSize = SIMD2<Float>(1.66, 1.0375) * frameScale
    static let frameSize = (SIMD2<Float>(1.66, 1.0375) + SIMD2(repeating: 2 * frameEdge)) * frameScale
    // The frames hung in the gallery rooms are this many times the designer's frame (frame_scale in the handoff file); the frames on the wall of the other pages have their own scale.
    static let galleryScale: Float = 1.271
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

    // Which room a place in the painting row hangs in, and which of that room's slots (0 is the first one named).
    static func roomSlot(place: Int) -> (room: Int, slot: Int) {
        let first = GallerySlides.firstCapacity
        guard place >= first else { return (0, max(place, 0)) }
        let later = place - first
        return (1 + later / GallerySlides.laterCapacity, later % GallerySlides.laterCapacity)
    }

    // The middle of the frame for a place in the painting row.
    static func hangPoint(place: Int) -> SIMD3<Float> {
        let (room, slot) = roomSlot(place: place)
        let spot = room == 0 ? firstAnchors[slot] : laterAnchors[slot]
        return SIMD3(roomX(room) + spot.x, spot.y, 0)
    }

    // The left side of a room, where it joins the one before it.
    static func roomX(_ room: Int) -> Float { pitch * Float(max(room, 0)) }

    static func cameraX(room: Int) -> Float { roomX(room) + (room <= 0 ? firstRoomCameraLocalX : cameraLocalX) }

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
