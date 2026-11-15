//
//  SheetRipples.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Ring waves that spread over the sheet and fade away; they only lift the picture, never move the paint sideways.
nonisolated struct SheetRipples: Sendable {
    static let maxCount = 16
    static let lifetime: Float = 2
    static let speed: Float = 2.2
    static let height: Float = 0.06

    private struct Ripple: Sendable {
        var center: SIMD2<Float>
        var age: Float
        var strength: Float
    }

    private var ripples: [Ripple] = []

    var isEmpty: Bool { ripples.isEmpty }
    var count: Int { ripples.count }

    // Starts a wave at a spot on the sheet; the oldest wave goes first when there are too many.
    mutating func add(at center: SIMD2<Float>, strength: Float) {
        ripples.append(Ripple(center: center, age: 0, strength: strength))
        if ripples.count > Self.maxCount { ripples.removeFirst(ripples.count - Self.maxCount) }
    }

    // Ages every wave and drops the ones that have faded out.
    mutating func advance(dt: Float) {
        for k in ripples.indices { ripples[k].age += dt }
        ripples.removeAll { $0.age > Self.lifetime }
    }

    // How far the waves lift the sheet at a spot.
    func lift(at point: SIMD2<Float>) -> Float {
        var z: Float = 0
        for ripple in ripples {
            let fade = 1 - ripple.age / Self.lifetime
            let r = simd_distance(point, ripple.center) - ripple.age * Self.speed
            z += Self.height * ripple.strength * fade * fade * exp(-(r / 0.45) * (r / 0.45)) * sin(r * 10)
        }
        return z
    }
}
