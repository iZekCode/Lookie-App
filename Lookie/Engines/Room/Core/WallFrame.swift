//
//  WallFrame.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// One picture frame on the wall of a page: where its middle is, how big it is next to a gallery frame, and whether it stands tall or wide.
nonisolated struct WallFrame: Equatable, Sendable, Identifiable {
    enum Shape: Equatable, Sendable {
        case landscape
        case portrait
    }

    let id: String
    // In metres: x from the middle of the wall (left is negative), y up from the floor.
    var center: SIMD2<Float>
    var scale: Float
    var shape: Shape

    var size: SIMD2<Float> {
        let wide = GalleryRoomLayout.frameSize * scale
        return shape == .landscape ? wide : SIMD2(wide.y, wide.x)
    }
}
