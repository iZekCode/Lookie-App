//
//  Paint.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import Foundation
import simd

// The six paint colours. Four of them belong to the four characters.
nonisolated enum Paint {
    static let colors: [SIMD3<Float>] = [
        SIMD3(0.97, 0.38, 0.40),
        SIMD3(0.36, 0.64, 0.89),
        SIMD3(0.97, 0.82, 0.10),
        SIMD3(0.99, 0.55, 0.12),
        SIMD3(0.08, 0.66, 0.35),
        SIMD3(0.54, 0.42, 0.77),
    ]

    // The colour a character actually paints with: its own colour, except the orange, which paints a warm yellow (it shows as about #F4BE38 on the canvas).
    static func pigment(_ index: Int) -> SIMD3<Float> {
        index == 3 ? deepYellow : colors[index]
    }

    static let deepYellow = SIMD3<Float>(1.0, 0.84, 0.52)

    // How strongly oil paint shows its pigment; must match kOilSaturation, kOilDepth and kPaintLift in PaintShaders.metal.
    static let oilSaturation: Float = 1.8
    static let oilDepth: Float = 1.8
    static let oilLift: Float = 0.9

    // A pigment as it looks once laid as oil paint: more colourful and deeper, like the canvas shader shows it.
    static func asOil(_ pigment: SIMD3<Float>) -> SIMD3<Float> {
        let gray = simd_dot(pigment, SIMD3(0.299, 0.587, 0.114))
        let vivid = simd_clamp(SIMD3(repeating: gray) + (pigment - gray) * oilSaturation, .zero, .one)
        let power = oilDepth * oilLift
        return SIMD3(pow(vivid.x, power), pow(vivid.y, power), pow(vivid.z, power))
    }
}
