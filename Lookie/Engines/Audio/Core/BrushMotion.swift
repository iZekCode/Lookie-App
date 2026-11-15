//
//  BrushMotion.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import simd

// Turns how one hand moves the brush (how fast, how far, which way) into what the brush sound should do; speeds are in canvas units per second.
nonisolated struct BrushMotion: Sendable {
    static let silentBelow: Float = 0.08
    static let fastAt: Float = 4.5
    static let normalSpeed: Float = 2
    static let turnSpeed: Float = 0.6
    static let liftAfter: Float = 0.08
    static let accentGap: Float = 0.15
    static let dryFrom: Float = 0.6
    static let dryTo: Float = 5

    private(set) var isDown = false
    private(set) var strokeLength: Float = 0
    private var speed: Float = 0
    private var direction = SIMD2<Float>.zero
    private var sinceStep: Float = 0
    private var sinceAccent: Float = 1

    // How far into a long stroke the brush has got: 0 for a dab, 1 once the paint has been dragged a long way and the brush runs dry.
    var dryness: Float {
        let t = min(max((strokeLength - Self.dryFrom) / (Self.dryTo - Self.dryFrom), 0), 1)
        return t * t * (3 - 2 * t)
    }

    // Call every frame with the step the brush painted this frame (nil when it did not paint).
    mutating func update(step: (from: SIMD2<Float>, to: SIMD2<Float>)?, dt: Float) -> BrushScrubParams {
        sinceAccent += dt
        var accent = false
        if let step {
            let delta = step.to - step.from
            let length = simd_length(delta)
            let instant = length / max(dt, 1e-4)
            sinceStep = 0
            if !isDown {
                isDown = true
                strokeLength = 0
                speed = instant
                direction = .zero
                accent = true
                sinceAccent = 0
            } else {
                speed += (instant - speed) * (1 - exp(-dt / 0.05))
            }
            strokeLength += length
            if length > 1e-6, instant > Self.turnSpeed {
                let heading = delta / length
                if !accent, simd_length(direction) > 0.5, simd_dot(heading, direction) < -0.3, sinceAccent > Self.accentGap {
                    accent = true
                    sinceAccent = 0
                }
                let mixed = direction * 0.5 + heading * 0.5
                direction = simd_length(mixed) > 1e-3 ? simd_normalize(mixed) : heading
            }
        } else {
            sinceStep += dt
            speed *= exp(-dt / 0.05)
            if isDown, sinceStep >= Self.liftAfter {
                isDown = false
                speed = 0
                direction = .zero
            }
        }
        return params(accent: accent)
    }

    private func params(accent: Bool) -> BrushScrubParams {
        guard isDown else { return BrushScrubParams(level: 0, accent: accent) }
        let t = min(max((speed - Self.silentBelow) / (Self.fastAt - Self.silentBelow), 0), 1)
        let level = pow(t, 0.6)
        return BrushScrubParams(level: level,
                                scrub: min(max(speed / Self.normalSpeed, 0.15), 2.5),
                                pitch: 0.85 + 0.4 * level,
                                brightness: min(max(0.25 + 0.55 * level + 0.2 * dryness, 0), 1),
                                accent: accent)
    }
}
