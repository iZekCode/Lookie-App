//
//  RomTrendInsightTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct RomTrendInsightTests {
    private func points(_ values: [Double?]) -> [OverallReport.RomPoint] {
        values.enumerated().map { OverallReport.RomPoint(at: Date(timeIntervalSince1970: Double($0.offset) * 86_400), left: nil, right: $0.element) }
    }

    @Test func fewerThanSixMeasuredDaysGivesNothing() {
        #expect(RomTrendInsight(points: points([100]), side: .right) == nil)
        #expect(RomTrendInsight(points: points([100]), side: .left) == nil)
        #expect(RomTrendInsight(points: points([nil, 100, nil]), side: .right) == nil)
        #expect(RomTrendInsight(points: points([80, 90, 100, 110, 120]), side: .right) == nil)
        #expect(RomTrendInsight(points: points([80, nil, 90, 100, nil, 110, 120]), side: .right) == nil)
    }

    @Test func sixMeasuredDaysGiveAResult() {
        #expect(RomTrendInsight(points: points([80, 90, 100, 110, 120, 130]), side: .right) != nil)
    }

    @Test func risingLiftsAreUp() {
        let trend = RomTrendInsight(points: points([80, 90, 100, 110, 120, 130]), side: .right)
        #expect(trend?.direction == .up)
        #expect(trend?.degrees == 30)
    }

    @Test func fallingLiftsAreDown() {
        let trend = RomTrendInsight(points: points([130, 120, 110, 100, 90, 80]), side: .right)
        #expect(trend?.direction == .down)
        #expect(trend?.degrees == 30)
    }

    @Test func aChangeUnderTenDegreesIsSteady() {
        #expect(RomTrendInsight(points: points([100, 100, 100, 109, 109, 109]), side: .right)?.direction == .steady)
        #expect(RomTrendInsight(points: points([109, 109, 109, 100, 100, 100]), side: .right)?.direction == .steady)
        #expect(RomTrendInsight(points: points([100, 102, 99, 103, 98, 101]), side: .right)?.direction == .steady)
    }

    @Test func tenDegreesIsWhereTheTrendStarts() {
        let up = RomTrendInsight(points: points([100, 100, 100, 110, 110, 110]), side: .right)
        #expect(up?.direction == .up)
        #expect(up?.degrees == 10)
        let down = RomTrendInsight(points: points([110, 110, 110, 100, 100, 100]), side: .right)
        #expect(down?.direction == .down)
        #expect(down?.degrees == 10)
    }

    @Test func oneOddDayDoesNotMoveTheMedian() {
        #expect(RomTrendInsight(points: points([100, 100, 300, 100, 100, 100]), side: .right)?.direction == .steady)
        #expect(RomTrendInsight(points: points([100, 100, 100, 100, 100, 300]), side: .right)?.direction == .steady)
        #expect(RomTrendInsight(points: points([100, 100, 100, 100, 100, 0]), side: .right)?.direction == .steady)
    }

    @Test func aHalfWithAnEvenCountUsesTheTwoMiddleDays() {
        let trend = RomTrendInsight(points: points([90, 100, 110, 120, 120, 130, 140, 150]), side: .right)
        #expect(trend?.direction == .up)
        #expect(trend?.degrees == 30)
    }

    @Test func theMiddleDayOfAnOddCountIsLeftOut() {
        let trend = RomTrendInsight(points: points([100, 100, 100, 300, 110, 110, 110]), side: .right)
        #expect(trend?.direction == .up)
        #expect(trend?.degrees == 10)
    }

    @Test func daysWithoutTheArmAreSkipped() {
        let trend = RomTrendInsight(points: points([80, nil, 90, 100, nil, 110, 120, 130]), side: .right)
        #expect(trend?.direction == .up)
        #expect(trend?.degrees == 30)
    }
}
