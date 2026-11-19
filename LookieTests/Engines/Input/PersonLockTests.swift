//
//  PersonLockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 19/11/26.
//

import Testing
@testable import Lookie

struct PersonLockTests {
    private func body(x: Float, width: Float) -> BodyFrame {
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        points[BodyJoint.leftShoulder.rawValue] = BodyPoint(location: SIMD2(x - width / 2, 0.4), confidence: 1)
        points[BodyJoint.rightShoulder.rawValue] = BodyPoint(location: SIMD2(x + width / 2, 0.4), confidence: 1)
        return BodyFrame(points: points, imageAspect: 1)
    }

    @Test func locksOntoTheOneChildStandingInPlace() {
        var lock = PersonLock()
        let child = body(x: 0.5, width: 0.18)
        let farAway = body(x: 0.2, width: 0.06)
        let picked = lock.update(bodies: [farAway, child], at: 0)
        #expect(picked?.shoulders?.centerX == 0.5)
        #expect(lock.isLocked)
    }

    @Test func waitsWhenTwoPeopleStandInPlace() {
        var lock = PersonLock()
        let picked = lock.update(bodies: [body(x: 0.45, width: 0.18), body(x: 0.6, width: 0.18)], at: 0)
        #expect(picked == nil)
        #expect(!lock.isLocked)
    }

    @Test func keepsFollowingTheChildWhoMovesAside() {
        var lock = PersonLock()
        _ = lock.update(bodies: [body(x: 0.5, width: 0.18)], at: 0)
        let picked = lock.update(bodies: [body(x: 0.2, width: 0.08), body(x: 0.58, width: 0.18)], at: 0.02)
        #expect(picked?.shoulders?.centerX == 0.58)
    }

    @Test func ignoresAPersonOfAnotherSizeAtTheSameSpot() {
        var lock = PersonLock()
        _ = lock.update(bodies: [body(x: 0.5, width: 0.18)], at: 0)
        let picked = lock.update(bodies: [body(x: 0.52, width: 0.06)], at: 0.02)
        #expect(picked == nil)
        #expect(lock.isLocked)
    }

    @Test func holdsTheLockForAMomentWhenTheChildDisappears() {
        var lock = PersonLock()
        _ = lock.update(bodies: [body(x: 0.5, width: 0.18)], at: 0)
        _ = lock.update(bodies: [], at: 0.3)
        #expect(lock.isLocked)
        let picked = lock.update(bodies: [body(x: 0.5, width: 0.18)], at: 0.4)
        #expect(picked != nil)
    }

    @Test func locksAgainAfterTheChildIsGoneTooLong() {
        var lock = PersonLock()
        _ = lock.update(bodies: [body(x: 0.5, width: 0.18)], at: 0)
        _ = lock.update(bodies: [], at: 1)
        #expect(!lock.isLocked)
        let picked = lock.update(bodies: [body(x: 0.4, width: 0.2)], at: 1.1)
        #expect(picked?.shoulders?.centerX == 0.4)
    }
}
