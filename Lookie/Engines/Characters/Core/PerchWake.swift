//
//  PerchWake.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// When a sleeping character on the bottom edge wakes, how big its progress ring is, and how it drifts while awake.
nonisolated enum PerchWake {
    // 1 while a buddy is near or rubbing it, 0 when it may sleep.
    static func awakeGoal(buddyDistance: Float, rubProgress: Float) -> Float {
        buddyDistance < CanvasLayout.characterWakeRadius || rubProgress > 0 ? 1 : 0
    }

    static func sleepiness(awake: Float) -> Float { 1 - min(max(awake, 0), 1) }

    // The ring grows from a third to full size as the rub fills up, and is gone when nobody rubs.
    static func ringGoal(rubProgress: Float) -> Float {
        rubProgress > 0 ? 0.35 + min(rubProgress, 1) * 0.65 : 0
    }

    // A small float around its spot, only while awake; always a little forward.
    static func drift(clock: Float, index: Int, wake: Float) -> SIMD3<Float> {
        SIMD3(sin(clock * 0.9 + Float(index)) * 0.04 * wake, sin(clock * 1.3 + Float(index)) * 0.03 * wake, 0.02)
    }
}
