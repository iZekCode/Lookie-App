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
        #expect(DominanceInsight(dominance: [.left: 0.5, .right: 0.5]) == .balanced)
    }

    @Test func aClearLeadIsLeaning() {
        #expect(DominanceInsight(dominance: [.left: 0.4, .right: 0.6]) == .leaning(.right))
        #expect(DominanceInsight(dominance: [.left: 0.65, .right: 0.35]) == .leaning(.left))
    }

    @Test func aBigLeadIsStrong() {
        #expect(DominanceInsight(dominance: [.left: 0.1, .right: 0.9]) == .strong(.right))
    }

    @Test func fiftyFivePercentIsWhereLeaningStarts() {
        #expect(DominanceInsight(dominance: [.left: 0.46, .right: 0.54]) == .balanced)
        #expect(DominanceInsight(dominance: [.left: 0.45, .right: 0.55]) == .leaning(.right))
        #expect(DominanceInsight(dominance: [.left: 0.55, .right: 0.45]) == .leaning(.left))
    }

    @Test func seventyPercentIsWhereStrongStarts() {
        #expect(DominanceInsight(dominance: [.left: 0.31, .right: 0.69]) == .leaning(.right))
        #expect(DominanceInsight(dominance: [.left: 0.3, .right: 0.7]) == .strong(.right))
        #expect(DominanceInsight(dominance: [.left: 0.7, .right: 0.3]) == .strong(.left))
    }

    @Test func oneHandAloneIsStrong() {
        #expect(DominanceInsight(dominance: [.left: 1]) == .strong(.left))
    }
}
