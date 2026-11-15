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
        #expect(RomInsight(degrees: [.left: 60, .right: 80])?.level == .low)
        #expect(RomInsight(degrees: [.left: 60, .right: 120])?.level == .good)
        #expect(RomInsight(degrees: [.left: 160])?.level == .high)
    }

    @Test func armsFarApartNameTheHigherOne() {
        #expect(RomInsight(degrees: [.left: 100, .right: 130])?.higher == .right)
        #expect(RomInsight(degrees: [.left: 140, .right: 100])?.higher == .left)
    }

    @Test func armsCloseTogetherHaveNoHigherOne() {
        #expect(RomInsight(degrees: [.left: 100, .right: 110])?.higher == nil)
    }

    @Test func oneArmAloneHasNoHigherOne() {
        #expect(RomInsight(degrees: [.right: 120])?.higher == nil)
    }
}
