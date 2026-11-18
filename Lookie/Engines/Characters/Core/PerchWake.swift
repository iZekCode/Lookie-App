//
//  PerchWake.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// When a sleeping character on the bottom edge wakes, how big its progress ring is, and how it drifts while awake.
nonisolated enum PerchWake {
    static func awakeGoal(buddyDistance: Float, rubProgress: Float) -> Float {
        buddyDistance < CanvasLayout.characterWakeRadius || rubProgress > 0 ? 1 : 0
    }

    static func sleepiness(awake: Float) -> Float { 1 - min(max(awake, 0), 1) }

    static func ringGoal(rubProgress: Float) -> Float {
        rubProgress > 0 ? 0.35 + min(rubProgress, 1) * 0.65 : 0
    }

    static func drift(clock: Float, index: Int, wake: Float) -> SIMD3<Float> {
        SIMD3(sin(clock * 0.9 + Float(index)) * 0.04 * wake, sin(clock * 1.3 + Float(index)) * 0.03 * wake, 0.02)
    }
}
