//
//  RomInsightTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Testing
@testable import Lookie

struct RomInsightTests {
    @Test func noArmGivesNothing() {
        #expect(RomInsight(degrees: [:]) == nil)
    }

    @Test func levelFollowsTheHigherArm() {
        #expect(RomInsight(degrees: [.left: 60, .right: 80])?.level == .limited)
        #expect(RomInsight(degrees: [.left: 60, .right: 120])?.level == .fair)
        #expect(RomInsight(degrees: [.left: 60, .right: 140])?.level == .functional)
        #expect(RomInsight(degrees: [.left: 160])?.level == .high)
    }

    @Test func ninetyDegreesIsWhereLimitedEnds() {
        #expect(RomInsight(degrees: [.right: 89])?.level == .limited)
        #expect(RomInsight(degrees: [.right: 90])?.level == .fair)
    }

    @Test func oneHundredThirtyDegreesIsWhereFunctionalStarts() {
        #expect(RomInsight(degrees: [.right: 129])?.level == .fair)
        #expect(RomInsight(degrees: [.right: 130])?.level == .functional)
    }

    @Test func oneHundredFiftyDegreesIsWhereHighStarts() {
        #expect(RomInsight(degrees: [.right: 149])?.level == .functional)
        #expect(RomInsight(degrees: [.right: 150])?.level == .high)
    }

    @Test func armsFarApartNameTheHigherOne() {
        #expect(RomInsight(degrees: [.left: 100, .right: 130])?.higher == .right)
        #expect(RomInsight(degrees: [.left: 140, .right: 100])?.higher == .left)
    }

    @Test func armsCloseTogetherHaveNoHigherOne() {
        #expect(RomInsight(degrees: [.left: 100, .right: 110])?.higher == nil)
    }

    @Test func fifteenDegreesApartIsWhereOneArmIsHigher() {
        #expect(RomInsight(degrees: [.left: 100, .right: 114])?.higher == nil)
        #expect(RomInsight(degrees: [.left: 100, .right: 115])?.higher == .right)
        #expect(RomInsight(degrees: [.left: 115, .right: 100])?.higher == .left)
    }

    @Test func oneArmAloneHasNoHigherOne() {
        #expect(RomInsight(degrees: [.right: 120])?.higher == nil)
    }
}
