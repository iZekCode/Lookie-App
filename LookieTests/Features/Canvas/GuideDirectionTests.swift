//
//  GuideDirectionTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Testing
import simd
@testable import Lookie

struct GuideDirectionTests {
    @Test func aVectorPicksTheNearestOfEightWays() {
        #expect(GuideDirection(vector: SIMD2(1, 0)) == .east)
        #expect(GuideDirection(vector: SIMD2(1, 1)) == .northEast)
        #expect(GuideDirection(vector: SIMD2(0, 1)) == .north)
        #expect(GuideDirection(vector: SIMD2(-1, 1)) == .northWest)
        #expect(GuideDirection(vector: SIMD2(-1, 0)) == .west)
        #expect(GuideDirection(vector: SIMD2(-1, -1)) == .southWest)
        #expect(GuideDirection(vector: SIMD2(0, -1)) == .south)
        #expect(GuideDirection(vector: SIMD2(1, -1)) == .southEast)
    }

    @Test func aSlightlyOffVectorStillPicksTheSameWay() {
        #expect(GuideDirection(vector: SIMD2(1, 0.2)) == .east)
        #expect(GuideDirection(vector: SIMD2(0.2, 1)) == .north)
        #expect(GuideDirection(vector: SIMD2(-1, -0.15)) == .west)
    }

    @Test func groupsSplitClimbingFallingRightAndLeft() {
        #expect([GuideDirection.north, .northEast, .northWest].allSatisfy { $0.group == .up })
        #expect([GuideDirection.south, .southEast, .southWest].allSatisfy { $0.group == .down })
        #expect(GuideDirection.east.group == .right)
        #expect(GuideDirection.west.group == .left)
    }
}
