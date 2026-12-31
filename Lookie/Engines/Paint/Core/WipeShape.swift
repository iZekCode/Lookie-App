//
//  WipeShape.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import simd

// How wide the frog wipes and where: as wide as its body and head look on the canvas, right under them, for every brush size.
nonisolated enum WipeShape {
    // The width of the frog's body and head as it looks on the screen while it wipes, without the legs, and half its depth, both in the model's own units.
    static let bodyWidth: Float = 1.38
    static let halfDepth: Float = 0.6
    // How the body changes while it wipes: a little wider, a little lower and much flatter.
    static let press = SIMD3<Float>(1.08, 0.94, 0.65)

    struct Spot: Equatable, Sendable {
        var point: SIMD2<Float>
        var radius: Float
    }

    // How far the frog stands from the wall so that its flattened belly rests on the canvas.
    static func height(bodyScale: Float) -> Float {
        CanvasLayout.canvasZ + halfDepth * press.z * bodyScale
    }

    // What the child sees covered by the body: the camera stretches things that stand in front of the canvas, so both the place and the width go through it.
    static func spot(at position: SIMD3<Float>, bodyScale: Float, layout: CanvasLayout) -> Spot {
        let seen = layout.onCanvas(position)
        return Spot(point: seen.point, radius: bodyWidth * bodyScale / 2 * seen.magnification)
    }
}
