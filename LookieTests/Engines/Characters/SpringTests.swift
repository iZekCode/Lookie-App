//
//  SpringTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct SpringTests {
    @Test func spring1SettlesOnItsTarget() {
        var s = Spring1(0)
        for _ in 0..<240 { s.step(to: 1, stiffness: 160, damping: 14, dt: 1.0 / 60) }
        #expect(abs(s.value - 1) < 1e-3)
        #expect(abs(s.velocity) < 1e-2)
    }

    @Test func spring3SettlesOnItsTarget() {
        var s = Spring3(.zero)
        let target = SIMD3<Float>(1, -2, 0.5)
        for _ in 0..<240 { s.step(to: target, stiffness: 95, damping: 19.5, dt: 1.0 / 60) }
        #expect(simd_distance(s.value, target) < 1e-3)
    }

    @Test func aSpringWithLittleDampingOvershoots() {
        var s = Spring1(0)
        var peak: Float = 0
        for _ in 0..<120 {
            s.step(to: 1, stiffness: 220, damping: 6, dt: 1.0 / 60)
            peak = max(peak, s.value)
        }
        #expect(peak > 1)
    }

    @Test func aLongPauseStaysStable() {
        var s = Spring3(.zero)
        s.step(to: SIMD3(1, 1, 1), stiffness: 220, damping: 9, dt: 1)
        #expect(s.value.x.isFinite && abs(s.value.x) < 5)
    }

    @Test func noTimeMeansNoMovement() {
        var s = Spring1(3)
        s.step(to: 9, stiffness: 100, damping: 10, dt: 0)
        #expect(s.value == 3)
    }

    @Test func mixSlidesBetweenTwoColours() {
        let m = mix(SIMD3(0, 0, 0), SIMD3(1, 0.5, 0), 0.5)
        #expect(m == SIMD3(0.5, 0.25, 0))
    }
}
