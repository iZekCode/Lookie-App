//
//  DominanceInsightTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Testing
@testable import Lookie

struct DominanceInsightTests {
    @Test func noHandGivesNothing() {
        #expect(DominanceInsight(dominance: [:]) == nil)
    }

    @Test func closeSharesAreBalanced() {
        #expect(DominanceInsight(dominance: [.left: 0.46, .right: 0.54]) == .balanced)
    }

    @Test func aClearLeadIsLeaning() {
        #expect(DominanceInsight(dominance: [.left: 0.4, .right: 0.6]) == .leaning(.right))
        #expect(DominanceInsight(dominance: [.left: 0.65, .right: 0.35]) == .leaning(.left))
    }

    @Test func aBigLeadIsStrong() {
        #expect(DominanceInsight(dominance: [.left: 0.1, .right: 0.9]) == .strong(.right))
    }

    @Test func oneHandAloneIsStrong() {
        #expect(DominanceInsight(dominance: [.left: 1]) == .strong(.left))
    }
}
