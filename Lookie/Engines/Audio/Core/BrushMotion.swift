//
//  BrushMotion.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import simd

// Watches how one hand moves the brush (how fast and how far) and says when a stroke begins and ends; speeds are in canvas units per second.
nonisolated struct BrushMotion: Sendable {
    static let silentBelow: Float = 0.08
    static let fastAt: Float = 4.5
    static let liftAfter: Float = 0.08

    private(set) var isDown = false
    private(set) var strokeLength: Float = 0
    private var speed: Float = 0
    private var sinceStep: Float = 0

    // Call every frame with the step the brush painted this frame (nil when it did not paint).
    mutating func update(step: (from: SIMD2<Float>, to: SIMD2<Float>)?, dt: Float) -> BrushReading {
        var began = false
        var ended = false
        if let step {
            let delta = step.to - step.from
            let length = simd_length(delta)
            let instant = length / max(dt, 1e-4)
            sinceStep = 0
            if !isDown {
                isDown = true
                strokeLength = 0
                speed = instant
                began = true
            } else {
                speed += (instant - speed) * (1 - exp(-dt / 0.05))
            }
            strokeLength += length
        } else {
            sinceStep += dt
            speed *= exp(-dt / 0.05)
            if isDown, sinceStep >= Self.liftAfter {
                isDown = false
                ended = true
                speed = 0
            }
        }
        let t = isDown ? min(max((speed - Self.silentBelow) / (Self.fastAt - Self.silentBelow), 0), 1) : 0
        return BrushReading(level: pow(t, 0.6), strokeLength: strokeLength, began: began, ended: ended)
    }
}
