//
//  CritterWanderTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct CritterWanderTests {
    @Test func staysWhereFlyingIsAllowed() {
        var generator = SplitMix64(seed: 7)
        var wander = CritterWander(start: SIMD2(0.5, 0.4), using: &generator)
        var outside = 0
        for _ in 0..<5000 {
            wander.step(dt: 1.0 / 30, using: &generator)
            if !CalibrationLayout.isFlyable(wander.position) { outside += 1 }
        }
        #expect(outside == 0)
    }

    @Test func neverMovesFasterThanTheSpeed() {
        var generator = SplitMix64(seed: 3)
        var wander = CritterWander(start: SIMD2(0.5, 0.4), using: &generator)
        var worst: Float = 0
        for _ in 0..<2000 {
            let before = wander.position
            wander.step(dt: 1.0 / 30, using: &generator)
            worst = max(worst, simd_length(wander.position - before))
        }
        #expect(worst <= CritterWander.speed / 30 + 0.0001)
    }

    @Test func actuallyTravels() {
        var generator = SplitMix64(seed: 5)
        let start = SIMD2<Float>(0.5, 0.4)
        var wander = CritterWander(start: start, using: &generator)
        var farthest: Float = 0
        for _ in 0..<600 {
            wander.step(dt: 1.0 / 30, using: &generator)
            farthest = max(farthest, simd_length(wander.position - start))
        }
        #expect(farthest > 0.15)
    }

    @Test func resumeStartsFromTheGivenPoint() {
        var generator = SplitMix64(seed: 11)
        var wander = CritterWander(start: SIMD2(0.5, 0.4), using: &generator)
        wander.resume(at: SIMD2(0.3, 0.3), using: &generator)
        #expect(wander.position == SIMD2(0.3, 0.3))
        wander.step(dt: 1.0 / 30, using: &generator)
        #expect(simd_length(wander.position - SIMD2(0.3, 0.3)) <= CritterWander.speed / 30 + 0.0001)
    }

    @Test func sameSeedGivesTheSamePath() {
        var g1 = SplitMix64(seed: 21)
        var g2 = SplitMix64(seed: 21)
        var a = CritterWander(start: SIMD2(0.5, 0.4), using: &g1)
        var b = CritterWander(start: SIMD2(0.5, 0.4), using: &g2)
        for _ in 0..<300 {
            a.step(dt: 1.0 / 30, using: &g1)
            b.step(dt: 1.0 / 30, using: &g2)
        }
        #expect(a == b)
    }

    @Test func theBottomMiddleForTheBucketsIsNotFlyable() {
        #expect(!CalibrationLayout.isFlyable(SIMD2(0.35, 0.7)))
        #expect(!CalibrationLayout.isFlyable(SIMD2(0.65, 0.7)))
    }

    @Test func theBottomSidesAreFlyableAgain() {
        #expect(CalibrationLayout.isFlyable(SIMD2(0.15, 0.7)))
        #expect(CalibrationLayout.isFlyable(SIMD2(0.85, 0.7)))
    }

    @Test func theMiddleIsFlyableAndTheEdgesAreNot() {
        #expect(CalibrationLayout.isFlyable(SIMD2(0.5, 0.4)))
        #expect(!CalibrationLayout.isFlyable(SIMD2(0.02, 0.4)))
        #expect(!CalibrationLayout.isFlyable(SIMD2(0.5, 0.05)))
    }
}
