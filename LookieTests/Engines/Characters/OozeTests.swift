//
//  OozeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct OozeTests {
    @Test func holdingStillAddsTime() {
        #expect(Ooze.holdTime(after: 0.5, pressing: true, planarSpeed: 0.05, dt: 0.1) == 0.6)
    }

    @Test func notPressingResetsTheHold() {
        #expect(Ooze.holdTime(after: 0.5, pressing: false, planarSpeed: 0, dt: 0.1) == 0)
    }

    @Test func wipingResetsTheHold() {
        #expect(Ooze.holdTime(after: 0.5, pressing: true, planarSpeed: 1, dt: 0.1) == 0)
    }

    @Test func slowDriftKeepsTheHoldWithoutGrowingIt() {
        #expect(Ooze.holdTime(after: 0.5, pressing: true, planarSpeed: 0.3, dt: 0.1) == 0.5)
    }

    @Test func noProgressBeforeTheDelay() {
        #expect(Ooze.progress(holdTime: Ooze.delay) == nil)
        #expect(Ooze.progress(holdTime: 0) == nil)
    }

    @Test func progressGrowsToOne() throws {
        let half = try #require(Ooze.progress(holdTime: Ooze.delay + Ooze.growth / 2))
        #expect(abs(half - 0.5) < 1e-5)
        #expect(Ooze.progress(holdTime: 100) == 1)
    }

    @Test func flowEasesInAfterTheDelay() {
        #expect(Ooze.flow(holdTime: Ooze.delay) == 0)
        #expect(Ooze.flow(holdTime: Ooze.delay + 0.35) == 1)
        let middle = Ooze.flow(holdTime: Ooze.delay + 0.175)
        #expect(middle > 0.4 && middle < 0.6)
    }

    @Test func swellStopsAtItsCap() {
        #expect(Ooze.swell(holdTime: 0) == 0)
        #expect(Ooze.swell(holdTime: 100) == Ooze.growth)
    }

    @Test func moreHoldingLaysMorePaint() {
        let early = Ooze.amount(flow: 0.5, swell: 0.1)
        let late = Ooze.amount(flow: 1, swell: 3)
        #expect(late > early)
        #expect(early > 0.12)
    }
}
