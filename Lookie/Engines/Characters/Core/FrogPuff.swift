//
//  FrogPuff.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// The frog's body motion as plain numbers: the throat puffing, the back legs swinging out and the eye bulbs swelling.
nonisolated enum FrogPuff {
    // The scale of the belly: it puffs with the beat, and breathes faster and deeper while painting.
    static func belly(clock: Float, painting: Bool, beatPulse: Float) -> SIMD3<Float> {
        let breath = sin(clock * (painting ? 9 : 2.6)) * (painting ? 0.05 : 0.03)
        return SIMD3(1 + beatPulse * 0.12 + breath, 1 + beatPulse * 0.18 + breath, 1 + beatPulse * 0.1)
    }

    // Where the back legs swing to: the lag is how far they trail behind sideways travel; side is -1 for the left leg and 1 for the right.
    static func legTarget(velocityX: Float) -> Float {
        -velocityX * 0.05
    }

    static func legAngle(lag: Float, side: Float, painting: Bool) -> Float {
        side * (0.1 + abs(lag) * 0.8) * (painting ? 1.4 : 1)
    }

    static func bulbScale(clock: Float, index: Int, beatPulse: Float) -> Float {
        1 + sin(clock * 1.7 + Float(index) * 1.3) * 0.02 + beatPulse * 0.03
    }
}
