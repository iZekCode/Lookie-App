//
//  RoomLook.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import simd

// Everything the room needs to look like one time of day: its baked pictures, the sky and the small light for the moving animals.
nonisolated struct RoomLook: Equatable, Sendable {
    // The light for the animals: the way it travels (y up), its colour and a strength from 0 to 1.
    struct Light: Equatable, Sendable {
        let direction: SIMD3<Double>
        let color: SIMD3<Double>
        let strength: Double
    }

    // A soft light from everywhere, for the animals only.
    struct Ambient: Equatable, Sendable {
        let color: SIMD3<Double>
        let strength: Double
    }

    // The name of the sky picture node.
    let backdrop: String
    // Picture file for each atlas name, as written in the manifest.
    let lightmaps: [String: String]
    let light: Light
    let ambient: Ambient
    // How much of its own colour a picture drawn on top of the baked room shows (for example the easel drawing); nil when the room has none.
    var pictureTint: SIMD3<Double>? = nil
}
