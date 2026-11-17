//
//  HeatmapInsightTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Testing
@testable import Lookie

struct HeatmapInsightTests {
    private let columns = SessionStats.heatmapColumns
    private let rows = SessionStats.heatmapRows

    // Cells with `seconds` in every cell of the box (columns and rows, end excluded).
    private func box(columns cols: Range<Int>, rows rs: Range<Int>, seconds: Double = 1) -> [Double] {
        var cells = [Double](repeating: 0, count: columns * rows)
        for row in rs { for col in cols { cells[row * columns + col] = seconds } }
        return cells
    }

    private var everywhere: [Double] { box(columns: 0..<columns, rows: 0..<rows) }

    @Test func tooLittlePaintingGivesNothing() {
        let few = box(columns: 0..<1, rows: 0..<1, seconds: 2)
        #expect(HeatmapInsight(cells: [.left: few, .right: few], dominance: [:]) == nil)
        #expect(HeatmapInsight(cells: [:], dominance: [:]) == nil)
    }

    @Test func wrongSizedCellsGiveNothing() {
        #expect(HeatmapInsight(cells: [.left: [1, 2, 3]], dominance: [:]) == nil)
    }

    @Test func eachHandGetsItsOwnFinding() {
        let insight = HeatmapInsight(cells: [.left: box(columns: 0..<10, rows: 0..<6), .right: box(columns: 22..<32, rows: 14..<20)],
                                     dominance: [:])
        #expect(insight?.hands[.left]?.area?.zone == .topLeft)
        #expect(insight?.hands[.right]?.area?.zone == .bottomRight)
    }

    @Test func zoneIsWhereMostTimeWas() {
        func zone(_ cells: [Double]) -> HeatmapInsight.Zone? {
            HeatmapInsight(cells: [.right: cells], dominance: [:])?.hands[.right]?.area?.zone
        }
        #expect(zone(box(columns: 12..<20, rows: 7..<13)) == .center)
        #expect(zone(box(columns: 12..<20, rows: 0..<6)) == .top)
        #expect(zone(box(columns: 12..<20, rows: 14..<20)) == .bottom)
        #expect(zone(box(columns: 0..<10, rows: 7..<13)) == .left)
        #expect(zone(box(columns: 22..<32, rows: 7..<13)) == .right)
    }

    @Test func aSmallSpotIsFocused() {
        let spot = box(columns: 14..<18, rows: 8..<12)
        #expect(HeatmapInsight(cells: [.right: spot], dominance: [:])?.hands[.right]?.area?.reach == .focused)
    }

    @Test func wholeCanvasIsWide() {
        #expect(HeatmapInsight(cells: [.right: everywhere], dominance: [:])?.hands[.right]?.area?.reach == .wide)
    }

    @Test func aThinTrailAcrossTheCanvasIsWideEvenWithOneHotSpot() {
        var trail = [Double](repeating: 0, count: columns * rows)
        for row in [2, 6, 10, 14, 18] { for col in 0..<columns { trail[row * columns + col] = 1 } }
        trail[10 * columns] = 50
        #expect(HeatmapInsight(cells: [.left: trail], dominance: [:])?.hands[.left]?.area?.reach == .wide)
    }

    @Test func aHalfCanvasIsNeitherWideNorFocused() {
        let half = box(columns: 0..<14, rows: 0..<rows)
        #expect(HeatmapInsight(cells: [.left: half], dominance: [:])?.hands[.left]?.area?.reach == .normal)
    }

    @Test func aHandStayingOnItsHalfDoesNotCross() {
        let own = box(columns: 0..<14, rows: 0..<rows)
        #expect(HeatmapInsight(cells: [.left: own], dominance: [:])?.hands[.left]?.area?.crossesMiddle == false)
    }

    @Test func aHandOnTheOtherHalfCrosses() {
        let other = box(columns: 16..<columns, rows: 0..<rows)
        #expect(HeatmapInsight(cells: [.left: other], dominance: [:])?.hands[.left]?.area?.crossesMiddle == true)
        #expect(HeatmapInsight(cells: [.right: other], dominance: [:])?.hands[.right]?.area?.crossesMiddle == false)
    }

    @Test func useFollowsTheDominanceShare() {
        let cells: [Side: [Double]] = [.left: everywhere, .right: everywhere]
        let more = HeatmapInsight(cells: cells, dominance: [.left: 0.3, .right: 0.7])
        #expect(more?.hands[.right]?.use == .more)
        #expect(more?.hands[.left]?.use == .less)
        let equal = HeatmapInsight(cells: cells, dominance: [.left: 0.46, .right: 0.54])
        #expect(equal?.hands[.right]?.use == .equal)
        #expect(equal?.hands[.left]?.use == .equal)
        let leaning = HeatmapInsight(cells: cells, dominance: [.left: 0.35, .right: 0.65])
        #expect(leaning?.hands[.right]?.use == .more)
        #expect(leaning?.hands[.left]?.use == .less)
    }

    @Test func fiftyFivePercentIsWhereUseBecomesMore() {
        let cells: [Side: [Double]] = [.left: everywhere, .right: everywhere]
        let almost = HeatmapInsight(cells: cells, dominance: [.left: 0.46, .right: 0.54])
        #expect(almost?.hands[.right]?.use == .equal)
        #expect(almost?.hands[.left]?.use == .equal)
        let edge = HeatmapInsight(cells: cells, dominance: [.left: 0.45, .right: 0.55])
        #expect(edge?.hands[.right]?.use == .more)
        #expect(edge?.hands[.left]?.use == .less)
        let mirrored = HeatmapInsight(cells: cells, dominance: [.left: 0.55, .right: 0.45])
        #expect(mirrored?.hands[.left]?.use == .more)
        #expect(mirrored?.hands[.right]?.use == .less)
    }

    @Test func useIsWorkedOutFromTheCellsWithoutDominance() {
        let more = box(columns: 0..<columns, rows: 0..<rows, seconds: 3)
        let insight = HeatmapInsight(cells: [.left: more, .right: everywhere], dominance: [:])
        #expect(insight?.hands[.left]?.use == .more)
        #expect(insight?.hands[.right]?.use == .less)
    }

    @Test func aHandWithoutEnoughPaintingIsHardlyUsed() {
        let insight = HeatmapInsight(cells: [.right: everywhere], dominance: [:])
        #expect(insight?.hands[.left] == HeatmapInsight.Hand(use: .hardly, area: nil))
    }
}
