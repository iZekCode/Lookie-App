//
//  HandGain.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import simd

// Makes small hand movements reach further: with a gain of 2, a hand that moves 2 cm moves the character 4 cm, measured from the middle of the screen.
nonisolated enum HandGain {
    // A screen point (0 to 1, y down) stretched away from the middle, kept on the screen.
    static func scaled(_ point: SIMD2<Float>, gain: Float) -> SIMD2<Float> {
        let middle = SIMD2<Float>(repeating: 0.5)
        let moved = middle + (point - middle) * gain
        return simd_clamp(moved, SIMD2<Float>(repeating: 0), SIMD2<Float>(repeating: 1))
    }

    // Camera hands get the gain; a finger or Pencil touch stays exactly where it is, since it points straight at the screen.
    static func apply(_ hands: [HandState], gain: Float) -> [HandState] {
        guard gain != 1 else { return hands }
        return hands.map { hand in
            guard !hand.isPointer else { return hand }
            var moved = hand
            moved.position = scaled(hand.position, gain: gain)
            moved.velocity = hand.velocity * gain
            return moved
        }
    }
}
