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

    @Test func fewerThanTwoDaysGivesNothing() {
        #expect(RomTrendInsight(points: points([100]), side: .right) == nil)
        #expect(RomTrendInsight(points: points([100]), side: .left) == nil)
        #expect(RomTrendInsight(points: points([nil, 100, nil]), side: .right) == nil)
    }

    @Test func risingLiftsAreUp() {
        let trend = RomTrendInsight(points: points([80, 90, 100, 110]), side: .right)
        #expect(trend?.direction == .up)
        #expect(trend?.degrees == 20)
    }

    @Test func fallingLiftsAreDown() {
        #expect(RomTrendInsight(points: points([120, 110, 100, 90]), side: .right)?.direction == .down)
    }

    @Test func smallChangeIsSteady() {
        #expect(RomTrendInsight(points: points([100, 102, 99, 103]), side: .right)?.direction == .steady)
    }

    @Test func daysWithoutTheArmAreSkipped() {
        #expect(RomTrendInsight(points: points([80, nil, 120]), side: .right)?.direction == .up)
    }
}
