//
//  FigmaWall.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Turns a place on the 1561 by 1090 Figma screen into a place on the gallery wall, so a page can keep its old Figma sizes and positions with 3D frames.
nonisolated enum FigmaWall {
    static let width: Float = 1561
    static let height: Float = 1090

    // How many metres of wall one Figma point covers at the depth of the frames.
    static var metresPerPoint: Float {
        let depth = GalleryRoomLayout.cameraDistance - GalleryRoomLayout.frameDepth
        return 2 * depth * Float(tan(GalleryRoomLayout.horizontalFOV * .pi / 360)) / width
    }

    // x from the middle of the wall (left is negative).
    static func wallX(figma x: Float) -> Float { (x - width / 2) * metresPerPoint }

    // y up from the floor; the middle of the Figma screen is the camera height.
    static func wallY(figma y: Float) -> Float { GalleryRoomLayout.cameraHeight + (height / 2 - y) * metresPerPoint }
}
