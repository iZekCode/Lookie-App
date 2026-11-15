//
//  SnailWobble.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// How the snail's shell and eye stalks get flung by changes in speed and spring back, as plain numbers.
nonisolated enum SnailWobble {
    // How quickly the speed is changing, so a sudden start or stop can fling the shell.
    static func acceleration(velocity: SIMD3<Float>, previous: SIMD3<Float>, dt: Float) -> SIMD3<Float> {
        (velocity - previous) / max(dt, 1e-4)
    }

    // The shell is pushed against the acceleration; the stalks are pushed twice as hard.
    static func shellKick(acceleration: SIMD3<Float>, dt: Float) -> SIMD3<Float> {
        -acceleration * dt * 0.6
    }

    static func stalkKick(acceleration: SIMD3<Float>, dt: Float) -> SIMD3<Float> {
        -acceleration * dt * 1.2
    }

    // The shell rests slightly lifted by the beat.
    static func shellRest(beatPulse: Float) -> SIMD3<Float> {
        SIMD3(0, beatPulse * 0.02, 0)
    }

    // Each stalk sways gently on its own rhythm.
    static func stalkRest(clock: Float, index: Int) -> SIMD3<Float> {
        SIMD3(sin(clock * 2 + Float(index)) * 0.08, 0, 0)
    }

    static func shellAngles(lag: SIMD3<Float>) -> SIMD3<Float> {
        SIMD3(lag.y * 0.8, 0, -lag.x * 1.4)
    }

    static func stalkAngles(lag: SIMD3<Float>, index: Int) -> SIMD3<Float> {
        SIMD3(lag.y * 1.2, 0, -lag.x * 2.2 + (Float(index) * 2 - 1) * -0.15)
    }
}
