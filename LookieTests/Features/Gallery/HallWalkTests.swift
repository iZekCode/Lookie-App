//
//  HallWalkTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct HallWalkTests {
    @Test func startsSettledInFrontOfTheFirstPainting() {
        let walk = HallWalk()
        #expect(walk.x == 0)
        #expect(walk.index == 0)
        #expect(walk.isSettled)
    }

    @Test func jumpingWithoutAnimationArrivesAtOnce() {
        var walk = HallWalk()
        walk.go(to: 3, animated: false)
        #expect(walk.x == 3 * HallWalk.spacing)
        #expect(walk.isSettled)
        #expect(walk.bob == 0)
    }

    @Test func walkingTakesTimeAndEndsInFrontOfThePainting() {
        var walk = HallWalk()
        walk.go(to: 1)
        #expect(!walk.isSettled)
        walk.advance(dt: HallWalk.baseDuration / 2)
        #expect(walk.x > 0 && walk.x < HallWalk.spacing)
        walk.advance(dt: HallWalk.baseDuration)
        #expect(walk.isSettled)
        #expect(walk.x == HallWalk.spacing)
        #expect(walk.bob == 0)
    }

    @Test func walkingBackWorksToo() {
        var walk = HallWalk()
        walk.go(to: 2, animated: false)
        walk.go(to: 1)
        walk.advance(dt: 10)
        #expect(walk.x == HallWalk.spacing)
        #expect(walk.index == 1)
    }

    @Test func longJumpsWalkLongerButNotForever() {
        var near = HallWalk()
        near.go(to: 1)
        var far = HallWalk()
        far.go(to: 40)
        near.advance(dt: HallWalk.baseDuration)
        far.advance(dt: HallWalk.baseDuration)
        #expect(near.isSettled)
        #expect(!far.isSettled)
        far.advance(dt: HallWalk.longestDuration)
        #expect(far.isSettled)
    }

    @Test func goingToTheSamePaintingDoesNotWalk() {
        var walk = HallWalk()
        walk.go(to: 0)
        #expect(walk.isSettled)
    }
}
