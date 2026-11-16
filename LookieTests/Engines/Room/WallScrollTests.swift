//
//  WallScrollTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct WallScrollTests {
    private func settle(_ scroll: inout WallScroll, seconds: Float) {
        var time: Float = 0
        while time < seconds {
            scroll.step(by: 1.0 / 60)
            time += 1.0 / 60
        }
    }

    @Test func dragMovesTheOffsetOneToOne() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: 2)
        #expect(scroll.offset == 2)
    }

    @Test func dragPastTheEndMovesOnlyAThird() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: 10)
        scroll.drag(by: 3)
        #expect(abs(scroll.offset - 11) < 0.0001)
    }

    @Test func dragPastTheTopMovesOnlyAThird() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: -3)
        #expect(abs(scroll.offset - -1) < 0.0001)
    }

    @Test func releaseCarriesOnAndSlowsDown() {
        var scroll = WallScroll(limit: 100)
        scroll.release(velocity: 6)
        scroll.step(by: 1.0 / 60)
        #expect(scroll.offset > 0)
        settle(&scroll, seconds: 8)
        #expect(!scroll.isMoving)
        #expect(scroll.offset > 0.5)
    }

    @Test func anOffsetBelowTheTopSpringsBack() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: -3)
        scroll.release(velocity: 0)
        settle(&scroll, seconds: 3)
        #expect(scroll.offset >= 0 && scroll.offset < 0.01)
    }

    @Test func anOffsetPastTheLimitSpringsBack() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: 10)
        scroll.drag(by: 6)
        scroll.release(velocity: 0)
        settle(&scroll, seconds: 3)
        #expect(scroll.offset <= 10 && scroll.offset > 9.99)
    }

    @Test func aFlingPastTheEndComesBackInside() {
        var scroll = WallScroll(limit: 3)
        scroll.release(velocity: 40)
        settle(&scroll, seconds: 6)
        #expect(scroll.offset <= 3 && scroll.offset > 2.99)
        #expect(!scroll.isMoving)
    }

    @Test func aNegativeLimitActsAsZero() {
        var scroll = WallScroll(limit: -4)
        #expect(scroll.limit == 0)
        scroll.drag(by: 2)
        scroll.release(velocity: 0)
        settle(&scroll, seconds: 3)
        #expect(scroll.offset >= 0 && scroll.offset < 0.01)
    }

    @Test func aZeroOrHugeStepStaysFinite() {
        var scroll = WallScroll(limit: 5)
        scroll.release(velocity: 3)
        for seconds: Float in [0, 1e6, .infinity, .nan, -1] { scroll.step(by: seconds) }
        #expect(scroll.offset.isFinite)
        settle(&scroll, seconds: 6)
        #expect(scroll.offset >= 0 && scroll.offset <= 5)
    }

    @Test func aChangedLimitPullsAnOutOfRangeOffsetBack() {
        var scroll = WallScroll(limit: 10)
        scroll.drag(by: 9)
        scroll.limit = 2
        settle(&scroll, seconds: 4)
        #expect(scroll.offset <= 2 && scroll.offset > 1.99)
    }
}
