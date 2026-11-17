//
//  OverallReport.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation

// Everything the "Aktivitas keseluruhan" page shows for a date range, worked out from the saved paintings and their stats.
nonisolated struct OverallReport: Equatable, Sendable {
    // The best arm lift of a day (or of one painting) per hand; a hand with no number is left out of the chart.
    struct RomPoint: Equatable, Sendable {
        let at: Date
        let left: Double?
        let right: Double?
    }

    let range: ReportRange
    let sessionCount: Int
    let activeDays: Int
    // How many days in a row the child painted, counted back from the newest painting day in the range.
    let streak: Int
    let streakStart: Date?
    let totalDuration: TimeInterval
    let lastActivity: Date?
    // Each hand's share of the fist time over the range; empty when no hand painted.
    let dominance: [Side: Double]
    let romSeries: [RomPoint]
    // How much more or less than the range before (0.15 is 15 percent); nil when there is nothing to compare with.
    let sessionChange: Double?
    let durationChange: Double?

    // `paintings` is the whole list and `stats` the stats of those that have any; deleted paintings never count.
    init(range: ReportRange, paintings: [Painting], stats: [Painting.ID: SessionStats],
         compareWithPrevious: Bool, calendar: Calendar) {
        self.range = range
        let inRange = paintings.filter { !$0.isDeleted && range.contains($0.paintedAt, calendar: calendar) }
        sessionCount = inRange.count
        let days = Set(inRange.map { calendar.startOfDay(for: $0.paintedAt) })
        activeDays = days.count
        (streak, streakStart) = Self.streak(of: days, calendar: calendar)
        totalDuration = Self.duration(of: inRange, stats: stats)
        lastActivity = inRange.map(\.paintedAt).max()
        dominance = Self.dominance(of: inRange, stats: stats)
        romSeries = Self.romSeries(of: inRange, stats: stats, oneDay: range.dayCount(calendar: calendar) == 1, calendar: calendar)

        if compareWithPrevious {
            let before = range.previous(calendar: calendar)
            let earlier = paintings.filter { !$0.isDeleted && before.contains($0.paintedAt, calendar: calendar) }
            sessionChange = earlier.isEmpty ? nil : Double(inRange.count - earlier.count) / Double(earlier.count)
            let earlierDuration = Self.duration(of: earlier, stats: stats)
            durationChange = earlierDuration > 0 ? (totalDuration - earlierDuration) / earlierDuration : nil
        } else {
            sessionChange = nil
            durationChange = nil
        }
    }

    // Whole days from the newest painting in the range to today (0 is today); nil when the range has none.
    func daysSinceLastActivity(today: Date, calendar: Calendar) -> Int? {
        guard let lastActivity else { return nil }
        let from = calendar.startOfDay(for: lastActivity), to = calendar.startOfDay(for: today)
        return calendar.dateComponents([.day], from: from, to: to).day
    }

    // The highest arm lift of each hand over all the points; a hand that was never measured is left out.
    static func bestRom(of points: [RomPoint]) -> [Side: Double] {
        var best: [Side: Double] = [:]
        if let left = points.compactMap(\.left).max() { best[.left] = left }
        if let right = points.compactMap(\.right).max() { best[.right] = right }
        return best
    }

    // The points of one hand cut into unbroken runs, so a day without a number for that hand leaves a gap in the line.
    static func romRuns(_ points: [RomPoint], side: Side) -> [[RomPoint]] {
        var runs: [[RomPoint]] = []
        var current: [RomPoint] = []
        for point in points {
            if (side == .left ? point.left : point.right) != nil {
                current.append(point)
            } else if !current.isEmpty {
                runs.append(current)
                current = []
            }
        }
        if !current.isEmpty { runs.append(current) }
        return runs
    }

    private static func duration(of paintings: [Painting], stats: [Painting.ID: SessionStats]) -> TimeInterval {
        paintings.reduce(0) { $0 + (stats[$1.id]?.duration ?? 0) }
    }

    private static func streak(of days: Set<Date>, calendar: Calendar) -> (Int, Date?) {
        guard var current = days.max() else { return (0, nil) }
        var count = 1
        while let before = calendar.date(byAdding: .day, value: -1, to: current), days.contains(before) {
            current = before
            count += 1
        }
        return (count, current)
    }

    private static func dominance(of paintings: [Painting], stats: [Painting.ID: SessionStats]) -> [Side: Double] {
        var seconds: [Side: Double] = [:]
        for painting in paintings {
            seconds.merge(stats[painting.id]?.pinchSeconds ?? [:], uniquingKeysWith: +)
        }
        let total = seconds.values.reduce(0, +)
        guard total > 0 else { return [:] }
        return seconds.mapValues { $0 / total }
    }

    private static func romSeries(of paintings: [Painting], stats: [Painting.ID: SessionStats], oneDay: Bool,
                                  calendar: Calendar) -> [RomPoint] {
        var best: [Date: [Side: Double]] = [:]
        for painting in paintings {
            guard let rom = stats[painting.id]?.romDegrees, !rom.isEmpty else { continue }
            let key = oneDay ? painting.paintedAt : calendar.startOfDay(for: painting.paintedAt)
            best[key, default: [:]].merge(rom, uniquingKeysWith: max)
        }
        return best.keys.sorted().map { RomPoint(at: $0, left: best[$0]?[.left], right: best[$0]?[.right]) }
    }
}
