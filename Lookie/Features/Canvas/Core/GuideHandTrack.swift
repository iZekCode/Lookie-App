//
//  GuideHandTrack.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation
import simd

// What the camera (or a finger) says about one hand on the canvas this frame, in canvas units (y up).
nonisolated struct GuideHandInput: Equatable, Sendable {
    let slot: Int
    let position: SIMD2<Float>
    let tracking: Bool
    // True while the hand is a fist, so paint is really landing.
    let painting: Bool
}

// One hand followed over time: where it is, how fast it moves, and how long it has been gone.
nonisolated struct GuideHandTrack: Sendable {
    let slot: Int
    private(set) var position: SIMD2<Float> = .zero
    private(set) var velocity: SIMD2<Float> = .zero
    private(set) var isTracking = false
    private(set) var painting = false
    private(set) var lostFor: Float = 0
    private var seen = false

    // Canvas units per second, smoothed over about a third of a second so a tremble does not read as travelling.
    var activity: Float { simd_length(velocity) }

    init(slot: Int) {
        self.slot = slot
    }

    mutating func observe(_ input: GuideHandInput?, dt: Float) {
        guard let input, input.tracking else {
            isTracking = false
            painting = false
            lostFor += dt
            velocity = .zero
            return
        }
        painting = input.painting
        defer {
            isTracking = true
            lostFor = 0
            seen = true
        }
        guard seen, isTracking, dt > 0 else {
            position = input.position
            velocity = .zero
            return
        }
        let follow = 1 - exp(-dt * 10)
        let moved = position + (input.position - position) * follow
        let instant = (moved - position) / dt
        velocity += (instant - velocity) * (1 - exp(-dt * 3))
        position = moved
    }
}
