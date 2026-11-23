//
//  CelebrationFlight.swift
//  Lookie
//
//  Created by Rizki Laeli on 23/11/26.
//

import Foundation
import simd

// Where each character flies while the "you did it" message shows: they rise from the bottom and loop around the message in wide rings of a little different size, so they pass over the edges of the message but never over its words.
nonisolated enum CelebrationFlight {
    // How far round the message the circle reaches, as a share of the half screen.
    static let reachX: Float = 0.85
    static let reachY: Float = 0.72
    static let lap: Float = 6
    private static let rings: [Float] = [1, 0.96, 0.98, 0.95, 1, 0.97]

    // The spot for one character at this moment; `half` is the half size of what the camera sees, `centre` is the middle of the message.
    static func target(slot: Int, count: Int, clock: Float, centre: SIMD2<Float>, half: SIMD2<Float>, z: Float) -> SIMD3<Float> {
        let share = Float(slot) / Float(max(count, 1))
        let way: Float = slot % 2 == 0 ? 1 : -1
        let angle = (way * clock / lap + share) * 2 * .pi
        let ring = rings[slot % rings.count]
        let bob = sin(clock * 3 + Float(slot) * 1.7) * 0.12
        return SIMD3(centre.x + cos(angle) * half.x * reachX * ring,
                     centre.y + sin(angle) * half.y * reachY * ring + bob,
                     z)
    }

    // How often a character cheers, in seconds, and when each one starts so they do not all shout at once.
    static let cheerEvery: Float = 1.6

    static func cheerDelay(slot: Int) -> Float { 0.25 + Float(slot) * 0.5 }

    // How long a character takes to rise from its spot to the loop, and to settle back.
    static let launch: Float = 1.3
    static let landing: Float = 0.9

    // How far along a smooth move is (0 to 1, slow at both ends); each character leaves a moment after the one before.
    static func progress(elapsed: Float, slot: Int, length: Float) -> Float {
        let t = min(max((elapsed - Float(slot) * 0.12) / length, 0), 1)
        return t * t * (3 - 2 * t)
    }

    // A point on the way from one spot to another; `hop` bows the path upwards in the middle (going up), none at all makes a plain slide (going back down); `keepClear` bows the path sideways so it never cuts through the middle, where the words are.
    static func glide(from: SIMD3<Float>, to: SIMD3<Float>, progress t: Float, hop: Float = 0, keepClear: Float = 0) -> SIMD3<Float> {
        var point = from + (to - from) * t
        point.y += sin(t * .pi) * hop
        let middle = (from.x + to.x) / 2
        point.x += (middle >= 0 ? 1 : -1) * max(0, keepClear - abs(middle)) * sin(t * .pi)
        return point
    }
}
