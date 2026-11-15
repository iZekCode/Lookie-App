//
//  PerchWakeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct PerchWakeTests {
    @Test func wakesWhenABuddyIsNear() {
        #expect(PerchWake.awakeGoal(buddyDistance: CanvasLayout.characterWakeRadius - 0.01, rubProgress: 0) == 1)
        #expect(PerchWake.awakeGoal(buddyDistance: CanvasLayout.characterWakeRadius + 0.01, rubProgress: 0) == 0)
    }

    @Test func staysAwakeWhileRubbedEvenWhenFar() {
        #expect(PerchWake.awakeGoal(buddyDistance: 10, rubProgress: 0.2) == 1)
        #expect(PerchWake.awakeGoal(buddyDistance: .infinity, rubProgress: 0) == 0)
    }

    @Test func sleepinessIsTheOppositeOfAwakeAndStaysInRange() {
        #expect(PerchWake.sleepiness(awake: 0) == 1)
        #expect(PerchWake.sleepiness(awake: 1) == 0)
        #expect(PerchWake.sleepiness(awake: 1.4) == 0)
        #expect(PerchWake.sleepiness(awake: -0.3) == 1)
    }

    @Test func ringGrowsWithTheRubAndVanishesWithoutOne() {
        #expect(PerchWake.ringGoal(rubProgress: 0) == 0)
        #expect(abs(PerchWake.ringGoal(rubProgress: 0.001) - 0.35) < 0.01)
        #expect(abs(PerchWake.ringGoal(rubProgress: 1) - 1) < 1e-5)
        #expect(PerchWake.ringGoal(rubProgress: 3) == PerchWake.ringGoal(rubProgress: 1))
    }

    @Test func aSleepingCharacterDoesNotSwayButAlwaysLeansForward() {
        let asleep = PerchWake.drift(clock: 3, index: 1, wake: 0)
        #expect(asleep == SIMD3(0, 0, 0.02))
        let awake = PerchWake.drift(clock: 3, index: 1, wake: 1)
        #expect(awake.z == 0.02)
        #expect(abs(awake.x) <= 0.04 && abs(awake.y) <= 0.03)
    }
}
