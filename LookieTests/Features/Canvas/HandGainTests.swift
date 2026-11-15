//
//  HandGainTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Testing
import simd
@testable import Lookie

struct HandGainTests {
    private func hand(_ x: Float, _ y: Float, pointer: Bool = false) -> HandState {
        HandState(slot: 0, pose: .fist, position: SIMD2(x, y), velocity: SIMD2(0.1, -0.2), tracking: true, isPointer: pointer)
    }

    @Test func aGainOfOneChangesNothing() {
        #expect(HandGain.scaled(SIMD2(0.3, 0.8), gain: 1) == SIMD2(0.3, 0.8))
    }

    @Test func aGainOfTwoDoublesTheDistanceFromTheMiddle() {
        let moved = HandGain.scaled(SIMD2(0.6, 0.4), gain: 2)
        #expect(abs(moved.x - 0.7) < 1e-6)
        #expect(abs(moved.y - 0.3) < 1e-6)
    }

    @Test func theMiddleStaysInTheMiddle() {
        #expect(HandGain.scaled(SIMD2(0.5, 0.5), gain: 3) == SIMD2(0.5, 0.5))
    }

    @Test func theResultNeverLeavesTheScreen() {
        #expect(HandGain.scaled(SIMD2(0.95, 0.02), gain: 3) == SIMD2(1, 0))
    }

    @Test func cameraHandsGetTheGainAndSpeedUp() {
        let moved = HandGain.apply([hand(0.6, 0.5)], gain: 2)
        #expect(abs(moved[0].position.x - 0.7) < 1e-6)
        #expect(moved[0].velocity == SIMD2(0.2, -0.4))
    }

    @Test func aTouchKeepsItsPlace() {
        let touch = hand(0.6, 0.5, pointer: true)
        #expect(HandGain.apply([touch], gain: 3)[0].position == touch.position)
    }

    @Test func noHandsStayNoHands() {
        #expect(HandGain.apply([], gain: 2).isEmpty)
    }
}
