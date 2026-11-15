//
//  SnailWobbleTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct SnailWobbleTests {
    @Test func accelerationIsTheChangeInSpeedOverTime() {
        let a = SnailWobble.acceleration(velocity: SIMD3(2, 0, 0), previous: SIMD3(1, 0, 0), dt: 0.5)
        #expect(a == SIMD3(2, 0, 0))
    }

    @Test func aZeroFrameDoesNotDivideByZero() {
        let a = SnailWobble.acceleration(velocity: SIMD3(1, 0, 0), previous: .zero, dt: 0)
        #expect(a.x.isFinite)
    }

    @Test func kicksPushAgainstTheAcceleration() {
        let a = SIMD3<Float>(5, 0, 0)
        #expect(SnailWobble.shellKick(acceleration: a, dt: 0.1).x < 0)
        #expect(SnailWobble.stalkKick(acceleration: a, dt: 0.1).x < SnailWobble.shellKick(acceleration: a, dt: 0.1).x)
    }

    @Test func theBeatLiftsTheShell() {
        #expect(SnailWobble.shellRest(beatPulse: 0) == .zero)
        #expect(SnailWobble.shellRest(beatPulse: 1).y > 0)
    }

    @Test func stalksSwayOnTheirOwnRhythm() {
        #expect(SnailWobble.stalkRest(clock: 1, index: 0).x != SnailWobble.stalkRest(clock: 1, index: 1).x)
        #expect(abs(SnailWobble.stalkRest(clock: 3, index: 1).x) <= 0.08)
    }

    @Test func aRestingShellIsNotTilted() {
        #expect(SnailWobble.shellAngles(lag: .zero) == .zero)
    }

    @Test func laggingSidewaysTiltsTheShellTheOtherWay() {
        #expect(SnailWobble.shellAngles(lag: SIMD3(1, 0, 0)).z < 0)
    }

    @Test func stalksSpreadApartAtRest() {
        let left = SnailWobble.stalkAngles(lag: .zero, index: 0)
        let right = SnailWobble.stalkAngles(lag: .zero, index: 1)
        #expect(left.z > 0 && right.z < 0)
    }
}
