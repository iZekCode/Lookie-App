//
//  OverallReportTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct OverallReportTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func at(month: Int = 11, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    private func week() -> ReportRange {
        ReportRange(start: at(2), end: at(8), calendar: calendar)
    }

    private func painting(month: Int = 11, _ day: Int, hour: Int = 12, deleted: Bool = false) -> Painting {
        Painting(paintedAt: at(month: month, day, hour: hour), deletedAt: deleted ? at(month: month, day, hour: 13) : nil)
    }

    private func stats(duration: TimeInterval = 0, rom: [Side: Double] = [:], pinch: [Side: Double] = [:]) -> SessionStats {
        var s = SessionStats()
        s.duration = duration
        s.romDegrees = rom
        s.pinchSeconds = pinch
        return s
    }

    private func report(_ paintings: [Painting], _ stats: [Painting.ID: SessionStats] = [:], in range: ReportRange? = nil,
                        compare: Bool = false) -> OverallReport {
        OverallReport(range: range ?? week(), paintings: paintings, stats: stats, compareWithPrevious: compare, calendar: calendar)
    }

    @Test func countsPaintingsAndActiveDaysInsideTheRangeOnly() {
        let list = [painting(1), painting(3, hour: 9), painting(3, hour: 15), painting(4, deleted: true), painting(5)]
        let r = report(list)
        #expect(r.sessionCount == 3)
        #expect(r.activeDays == 2)
    }

    @Test func totalDurationAddsStatsDurationsAndSkipsPaintingsWithoutStats() {
        let a = painting(3), touch = painting(3, hour: 15), b = painting(5)
        let r = report([a, touch, b], [a.id: stats(duration: 600), b.id: stats(duration: 300)])
        #expect(r.totalDuration == 900)
        #expect(r.sessionCount == 3)
    }

    @Test func streakIsTheRunOfDaysEndingOnTheNewestActiveDay() {
        let r = report([painting(3), painting(6), painting(7), painting(8)])
        #expect(r.streak == 3)
        #expect(r.streakStart == calendar.startOfDay(for: at(6)))
    }

    @Test func lastActivityIsTheNewestPaintingInTheRange() {
        let r = report([painting(3), painting(5, hour: 9), painting(5, hour: 17), painting(20)])
        #expect(r.lastActivity == at(5, hour: 17))
        #expect(report([]).lastActivity == nil)
    }

    @Test func dominanceAddsFistTimeAcrossTheRange() {
        let a = painting(3), b = painting(4)
        let r = report([a, b], [a.id: stats(pinch: [.left: 10, .right: 60]), b.id: stats(pinch: [.left: 30])])
        #expect(r.dominance[.left] == 0.4)
        #expect(r.dominance[.right] == 0.6)
    }

    @Test func romSeriesHasOnePointPerActiveDayWithTheBestPerHand() {
        let a = painting(3, hour: 9), b = painting(3, hour: 15), c = painting(5)
        let r = report([a, b, c], [a.id: stats(rom: [.left: 80, .right: 70]), b.id: stats(rom: [.left: 95]),
                                   c.id: stats(rom: [.right: 60])])
        #expect(r.romSeries.count == 2)
        #expect(r.romSeries[0].at == calendar.startOfDay(for: at(3)))
        #expect(r.romSeries[0].left == 95)
        #expect(r.romSeries[0].right == 70)
    }

    @Test func bestRomIsTheHighestLiftOfEachHandOverTheRange() {
        let a = painting(3), b = painting(4), c = painting(5)
        let r = report([a, b, c], [a.id: stats(rom: [.left: 80, .right: 70]), b.id: stats(rom: [.left: 120]), c.id: stats(rom: [.right: 90])])
        #expect(OverallReport.bestRom(of: r.romSeries) == [.left: 120, .right: 90])
    }

    @Test func bestRomLeavesOutAHandThatWasNeverMeasured() {
        let a = painting(3)
        let r = report([a], [a.id: stats(rom: [.left: 100])])
        #expect(OverallReport.bestRom(of: r.romSeries) == [.left: 100])
        #expect(OverallReport.bestRom(of: []).isEmpty)
    }

    @Test func romSeriesForOneDayHasOnePointPerPainting() {
        let late = painting(3, hour: 15), early = painting(3, hour: 9)
        let day = ReportRange(start: at(3), end: at(3), calendar: calendar)
        let r = report([late, early], [late.id: stats(rom: [.left: 90]), early.id: stats(rom: [.left: 80])], in: day)
        #expect(r.romSeries.map(\.at) == [early.paintedAt, late.paintedAt])
        #expect(r.romSeries.map(\.left) == [80, 90])
    }

    @Test func aHandWithoutRomLeavesAGapNotAZero() {
        let a = painting(3)
        let r = report([a], [a.id: stats(rom: [.right: 60])])
        #expect(r.romSeries.first?.left == nil)
        #expect(r.romSeries.first?.right == 60)
    }

    @Test func paintingsWithoutRomAreNotPlotted() {
        let a = painting(3)
        #expect(report([a], [a.id: stats(duration: 60)]).romSeries.isEmpty)
    }

    @Test func changesCompareWithThePreviousRangeOfTheSameLength() {
        let now = [painting(3), painting(4), painting(5), painting(6)]
        let before = [painting(month: 10, 27), painting(month: 10, 30)]
        var table: [Painting.ID: SessionStats] = [:]
        table[now[0].id] = stats(duration: 6000)
        table[before[0].id] = stats(duration: 5000)
        let r = report(now + before, table, compare: true)
        #expect(r.sessionChange == 1.0)
        #expect(r.durationChange == 0.2)
    }

    @Test func changeIsNilWhenThePreviousRangeIsEmptyOrComparisonIsOff() {
        let now = [painting(3)]
        let table = [now[0].id: stats(duration: 60)]
        let empty = report(now, table, compare: true)
        #expect(empty.sessionChange == nil)
        #expect(empty.durationChange == nil)
        let before = painting(month: 10, 27)
        let off = report(now + [before], table.merging([before.id: stats(duration: 60)]) { a, _ in a }, compare: false)
        #expect(off.sessionChange == nil)
    }

    @Test func romRunsBreakWhereAHandHasNoNumber() {
        let points = [OverallReport.RomPoint(at: at(3), left: 90, right: 70),
                      OverallReport.RomPoint(at: at(4), left: nil, right: 75),
                      OverallReport.RomPoint(at: at(5), left: 95, right: 80)]
        #expect(OverallReport.romRuns(points, side: .left).map { $0.map(\.at) } == [[at(3)], [at(5)]])
        #expect(OverallReport.romRuns(points, side: .right).count == 1)
        #expect(OverallReport.romRuns([], side: .left).isEmpty)
    }

    @Test func daysSinceTheLastActivityCountsWholeDays() {
        let r = report([painting(5, hour: 23)])
        #expect(r.daysSinceLastActivity(today: at(8, hour: 1), calendar: calendar) == 3)
        #expect(r.daysSinceLastActivity(today: at(5, hour: 1), calendar: calendar) == 0)
        #expect(report([]).daysSinceLastActivity(today: at(8), calendar: calendar) == nil)
    }

    @Test func emptyRangeGivesZerosAndNils() {
        let r = report([], compare: true)
        #expect(r.sessionCount == 0)
        #expect(r.activeDays == 0)
        #expect(r.streak == 0)
        #expect(r.streakStart == nil)
        #expect(r.totalDuration == 0)
        #expect(r.romSeries.isEmpty)
        #expect(r.dominance.isEmpty)
        #expect(r.sessionChange == nil)
    }
}
