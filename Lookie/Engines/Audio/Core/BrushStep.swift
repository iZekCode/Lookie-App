//
//  BrushStep.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

import simd

// One step of a brush on the canvas this frame: which hand, which animal, and which side of the screen it is on (-1 left to 1 right).
nonisolated struct BrushStep: Sendable {
    var slot: Int
    var from: SIMD2<Float>
    var to: SIMD2<Float>
    var pan: Float
    var tool: PaintTool
}
