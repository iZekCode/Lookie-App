//
//  BreakClockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct BreakClockTests {
    @Test func theBreakIsDueAfterFifteenMinutes() {
        var clock = BreakClock()
        let early = clock.advance(by: 14 * 60)
        let due = clock.advance(by: 60)
        #expect(!early)
        #expect(due)
    }

    @Test func itSaysDueOnlyOnce() {
        var clock = BreakClock(limit: 10)
        let first = clock.advance(by: 10)
        let second = clock.advance(by: 5)
        #expect(first)
        #expect(!second)
    }

    @Test func resetStartsAgain() {
        var clock = BreakClock(limit: 10)
        _ = clock.advance(by: 10)
        clock.reset()
        #expect(clock.painted == 0)
        let again = clock.advance(by: 10)
        #expect(again)
    }

    @Test func noTimeOrBackwardsTimeCountsNothing() {
        var clock = BreakClock(limit: 10)
        let none = clock.advance(by: 0)
        let back = clock.advance(by: -3)
        #expect(!none)
        #expect(!back)
        #expect(clock.painted == 0)
    }

    @Test func secondsLeftRoundsUpAndStopsAtZero() {
        let now = Date(timeIntervalSince1970: 100)
        #expect(BreakClock.secondsLeft(until: now.addingTimeInterval(1.2), now: now) == 2)
        #expect(BreakClock.secondsLeft(until: now.addingTimeInterval(-5), now: now) == 0)
    }

    @Test func restProgressGoesFromZeroToOne() {
        #expect(BreakClock.restProgress(secondsLeft: Int(BreakClock.restLength)) == 0)
        #expect(BreakClock.restProgress(secondsLeft: 0) == 1)
    }
}
