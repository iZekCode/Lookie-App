//
//  CritterWander.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// How a free animal flies around: it glides to a random spot, slows near the ends, then picks the next spot, never crossing the bottom middle where the buckets stand.
nonisolated struct CritterWander: Equatable, Sendable {
    // Picture heights per second at full speed.
    static let speed: Float = 0.12

    private(set) var position: SIMD2<Float>
    private var legStart: SIMD2<Float>
    private var goal: SIMD2<Float>
    private var travelled: Float = 0

    init(start: SIMD2<Float>, using generator: inout some RandomNumberGenerator) {
        position = start
        legStart = start
        goal = start
        chooseGoal(using: &generator)
    }

    // Starts flying again from where a hand let the animal go.
    mutating func resume(at point: SIMD2<Float>, using generator: inout some RandomNumberGenerator) {
        position = point
        chooseGoal(using: &generator)
    }

    mutating func step(dt: Float, using generator: inout some RandomNumberGenerator) {
        let length = simd_length(goal - legStart)
        guard length > 0.0001 else {
            chooseGoal(using: &generator)
            return
        }
        let ease = 0.3 + 0.7 * sin(Float.pi * min(travelled / length, 1))
        travelled = min(travelled + Self.speed * ease * dt, length)
        position = legStart + (goal - legStart) * (travelled / length)
        if travelled >= length - 0.0001 { chooseGoal(using: &generator) }
    }

    private mutating func chooseGoal(using generator: inout some RandomNumberGenerator) {
        legStart = position
        travelled = 0
        for _ in 0..<20 {
            let candidate = SIMD2(Float.random(in: CalibrationLayout.playX, using: &generator),
                                  Float.random(in: CalibrationLayout.playY, using: &generator))
            if simd_length(candidate - position) > 0.1, CalibrationLayout.isClear(from: position, to: candidate) {
                goal = candidate
                return
            }
        }
        goal = SIMD2(0.5, 0.4)
    }
}
