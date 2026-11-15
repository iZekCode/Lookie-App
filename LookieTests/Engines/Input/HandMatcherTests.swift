//
//  HandMatcherTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Testing
@testable import Lookie

struct HandMatcherTests {
    @Test func eachReadingTakesItsNearestHand() {
        let picks = HandMatcher.assign(costs: [[0.1, 0.5], [0.6, 0.2]], limit: 0.35)
        #expect(picks == [0, 1])
    }

    @Test func theBestTotalBeatsTheFirstReadingsNearestHand() {
        let picks = HandMatcher.assign(costs: [[0.10, 0.12], [0.30, 0.50]], limit: 0.6)
        #expect(picks == [1, 0])
    }

    @Test func aReadingFartherThanTheLimitStaysUnpaired() {
        let picks = HandMatcher.assign(costs: [[0.5, 0.6]], limit: 0.35)
        #expect(picks == [nil])
    }

    @Test func twoReadingsNeverShareOneHand() {
        let picks = HandMatcher.assign(costs: [[0.1], [0.2]], limit: 0.35)
        #expect(picks == [0, nil])
    }

    @Test func noReadingsOrNoHandsGiveNothing() {
        #expect(HandMatcher.assign(costs: [], limit: 0.35).isEmpty)
        #expect(HandMatcher.assign(costs: [[], []], limit: 0.35) == [nil, nil])
    }
}
