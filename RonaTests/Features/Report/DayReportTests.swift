//
//  DayReportTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Rona

struct DayReportTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func date(_ day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
    }

    private func painting(_ date: Date, template: String? = nil) -> Painting {
        Painting(templateID: template, paintedAt: date)
    }

    private func stats(rom: [Side: Double], pinch: [Side: Double], cell: Int, seconds: UInt16,
                       grips: [Side: Int] = [:], lean: Double = 0) -> SessionStats {
        var stats = SessionStats()
        stats.romDegrees = rom
        stats.pinchSeconds = pinch
        stats.heatmap[cell] = seconds
        stats.gripCycles = grips
        stats.maxTrunkLean = lean
        return stats
    }

    @Test func emptyDayHasNoStats() {
        let other = painting(date(2, hour: 10))
        let report = DayReport(day: date(1, hour: 12), paintings: [other],
                               sessions: [other.id: stats(rom: [.left: 90], pinch: [.left: 5], cell: 0, seconds: 100)],
                               calendar: calendar)

        #expect(report.paintings.isEmpty)
        #expect(report.stats == nil)
        #expect(report.questDone == false)
    }

    @Test func mergesSessions() throws {
        let morning = painting(date(1, hour: 9))
        let evening = painting(date(1, hour: 19), template: "quest-moon")
        let sessions = [
            morning.id: stats(rom: [.left: 80, .right: 120], pinch: [.left: 10, .right: 20],
                              cell: 5, seconds: 300, grips: [.right: 4], lean: 8),
            evening.id: stats(rom: [.left: 95, .right: 100], pinch: [.left: 10, .right: 40],
                              cell: 5, seconds: 200, grips: [.right: 3, .left: 1], lean: 18),
        ]
        let report = DayReport(day: date(1, hour: 12), paintings: [morning, evening], sessions: sessions,
                               questID: "quest-moon", calendar: calendar)

        #expect(report.paintings == [evening, morning])
        #expect(report.questDone)
        let stats = try #require(report.stats)
        #expect(stats.highestROM == [.left: 95, .right: 120])
        #expect(stats.heatmap[5] == 5)
        #expect(stats.heatmap.reduce(0, +) == 5)
        #expect(abs(stats.dominance[.right]! - 0.75) < 1e-9)
        #expect(abs(stats.dominance[.left]! - 0.25) < 1e-9)
        #expect(stats.gripCycles == [.right: 7, .left: 1])
        #expect(stats.maxTrunkLean == 18)
    }

    @Test func questIsNotDoneWhenAnotherTemplateWasPainted() {
        let other = painting(date(1, hour: 9), template: "circle")
        let report = DayReport(day: date(1, hour: 12), paintings: [other], questID: "quest-moon", calendar: calendar)
        #expect(report.questDone == false)
    }

    @Test func paintingsWithoutStatsCountButAddNothing() throws {
        let touch = painting(date(1, hour: 8))
        let tracked = painting(date(1, hour: 10))
        let sessions = [tracked.id: stats(rom: [.right: 110], pinch: [.right: 12], cell: 3, seconds: 50)]
        let report = DayReport(day: date(1, hour: 12), paintings: [tracked, touch], sessions: sessions, calendar: calendar)

        #expect(report.paintings.count == 2)
        let stats = try #require(report.stats)
        #expect(stats.highestROM == [.right: 110])
        #expect(stats.dominance == [.right: 1])
        #expect(stats.heatmap[3] == 0.5)

        let onlyTouch = DayReport(day: date(1, hour: 12), paintings: [touch], sessions: sessions, calendar: calendar)
        #expect(onlyTouch.paintings.count == 1)
        #expect(onlyTouch.stats == nil)
    }

    @Test func noPaintingTimeHasNoDominance() throws {
        let still = painting(date(1, hour: 10))
        let report = DayReport(day: date(1, hour: 12), paintings: [still],
                               sessions: [still.id: stats(rom: [.left: 60], pinch: [:], cell: 0, seconds: 0)],
                               calendar: calendar)
        #expect(try #require(report.stats).dominance.isEmpty)
    }

    @Test func heatmapCanBeFilteredByHand() {
        let count = SessionStats.heatmapColumns * SessionStats.heatmapRows
        var a = SessionStats()
        a.heatmap = Array(repeating: 100, count: count)
        a.sideHeatmaps = [.left: Array(repeating: 100, count: count)]
        var b = SessionStats()
        b.heatmap = Array(repeating: 200, count: count)
        b.sideHeatmaps = [.right: Array(repeating: 200, count: count)]

        #expect(DayReport.heatmap(of: [a, b], side: nil)?.first == 3)
        #expect(DayReport.heatmap(of: [a, b], side: .left)?.first == 1)
        #expect(DayReport.heatmap(of: [a, b], side: .right)?.first == 2)
        #expect(DayReport.heatmap(of: [a], side: .right) == nil)
        #expect(DayReport.heatmap(of: [b], side: nil)?.first == 2)
        #expect(DayReport.heatmap(of: [], side: nil) == nil)
    }

    @Test func heatmapCanBeFilteredByPainting() {
        let count = SessionStats.heatmapColumns * SessionStats.heatmapRows
        var a = SessionStats()
        a.heatmap = Array(repeating: 100, count: count)
        a.sideHeatmaps = [.left: Array(repeating: 100, count: count)]
        var b = SessionStats()
        b.heatmap = Array(repeating: 200, count: count)
        b.sideHeatmaps = [.right: Array(repeating: 200, count: count)]
        let first = PaintingSession(painting: painting(date(1, hour: 10)), stats: a)
        let second = PaintingSession(painting: painting(date(1, hour: 11)), stats: b)
        let both = [second, first]

        #expect(DayReport.heatmap(of: both, painting: nil, side: nil)?.first == 3)
        #expect(DayReport.heatmap(of: both, painting: first.id, side: nil)?.first == 1)
        #expect(DayReport.heatmap(of: both, painting: second.id, side: nil)?.first == 2)
        #expect(DayReport.heatmap(of: both, painting: first.id, side: .left)?.first == 1)
        #expect(DayReport.heatmap(of: both, painting: first.id, side: .right) == nil)
        #expect(DayReport.heatmap(of: both, painting: second.id, side: .right)?.first == 2)
    }

    @Test func aPaintingThatIsNotInTheSessionsHasNoHeatmap() {
        let session = PaintingSession(painting: painting(date(1, hour: 10)), stats: SessionStats())
        #expect(DayReport.heatmap(of: [session], painting: UUID(), side: nil) == nil)
    }
}
