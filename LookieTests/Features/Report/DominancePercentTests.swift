//
//  DominancePercentTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Testing
@testable import Lookie

struct DominancePercentTests {
    @Test func twoHandsAlwaysAddUpToOneHundred() {
        let percent = DominancePercent(dominance: [.left: 0.375, .right: 0.625])
        #expect(percent.left + percent.right == 100)
        #expect(percent.left == 38)
        #expect(percent.right == 62)
    }

    @Test func evenSplitIsFiftyFifty() {
        #expect(DominancePercent(dominance: [.left: 0.5, .right: 0.5]) == DominancePercent(dominance: [.left: 0.5, .right: 0.5]))
        #expect(DominancePercent(dominance: [.left: 0.5, .right: 0.5]).left == 50)
    }

    @Test func oneHandGetsAll() {
        let percent = DominancePercent(dominance: [.right: 1])
        #expect(percent.left == 0)
        #expect(percent.right == 100)
    }

    @Test func noHandIsZero() {
        #expect(DominancePercent(dominance: [:]) == DominancePercent(dominance: [.left: 0, .right: 0]))
        #expect(DominancePercent(dominance: [:]).left == 0)
        #expect(DominancePercent(dominance: [:]).right == 0)
    }
}
