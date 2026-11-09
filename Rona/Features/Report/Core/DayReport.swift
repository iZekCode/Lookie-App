//
//  DayReport.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Everything the Report page shows for one day: that day's paintings and their movement stats added together. Nothing is stored; it is built from the saved paintings.
nonisolated struct DayReport: Equatable, Sendable {
    // The day's movement numbers: the best of every painting, or the sum for counts and times.
    struct Stats: Equatable, Sendable {
        // Highest arm lift to the side per arm, in degrees.
        var highestROM: [Side: Double] = [:]
        // Straightest elbow per arm, in degrees.
        var elbowExtension: [Side: Double] = [:]
        // Highest wrist above its shoulder per arm, in shoulder widths.
        var reachHeight: [Side: Double] = [:]
        // Biggest area one painting reached per arm, in shoulder widths squared.
        var reachArea: [Side: Double] = [:]
        // Seconds of painting per canvas cell (32 by 20, row by row from the top left).
        var heatmap = [Double](repeating: 0, count: SessionStats.heatmapColumns * SessionStats.heatmapRows)
        // Each hand's share of the painting time (the shares add up to 1); empty when no hand painted.
        var dominance: [Side: Double] = [:]
        var gripCycles: [Side: Int] = [:]
        var maxTrunkLean: Double = 0
        // Seconds spent on the canvas.
        var duration: TimeInterval = 0
    }

    let day: Date
    // The day's paintings, newest first.
    let paintings: [Painting]
    // Nil when no painting that day has movement data (none made, or all made by touch).
    let stats: Stats?
    let questDone: Bool

    // `sessions` holds the stats of the paintings that have any; `questID` is the template of that day's quest.
    init(day: Date, paintings all: [Painting], sessions: [Painting.ID: SessionStats] = [:], questID: String? = nil,
         calendar: Calendar = .current) {
        self.day = calendar.startOfDay(for: day)
        let ofDay = all.paintings(on: day, calendar: calendar)
        paintings = ofDay
        questDone = questID.map { id in ofDay.contains { $0.templateID == id } } ?? false
        stats = Self.merge(ofDay.compactMap { sessions[$0.id] })
    }

    // Seconds of painting per canvas cell over some paintings, for one hand or both (`side` nil). Nil when none of them has a heatmap for that choice.
    static func heatmap(of sessions: [SessionStats], side: Side?) -> [Double]? {
        let count = SessionStats.heatmapColumns * SessionStats.heatmapRows
        var cells = [Double](repeating: 0, count: count)
        var found = false
        for session in sessions {
            let source: [UInt16]?
            if let side { source = session.sideHeatmaps[side] } else { source = session.heatmap }
            guard let source else { continue }
            found = true
            for (i, hundredths) in source.enumerated() where i < count { cells[i] += Double(hundredths) / 100 }
        }
        return found ? cells : nil
    }

    // The same, for the whole day (`painting` nil) or for one painting of it; nil when that painting is not among the sessions.
    static func heatmap(of sessions: [PaintingSession], painting: Painting.ID?, side: Side?) -> [Double]? {
        guard let painting else { return heatmap(of: sessions.map(\.stats), side: side) }
        guard let one = sessions.first(where: { $0.id == painting }) else { return nil }
        return heatmap(of: [one.stats], side: side)
    }

    private static func merge(_ sessions: [SessionStats]) -> Stats? {
        guard !sessions.isEmpty else { return nil }
        var stats = Stats()
        var painting: [Side: Double] = [:]
        for session in sessions {
            stats.highestROM.merge(session.romDegrees, uniquingKeysWith: max)
            stats.elbowExtension.merge(session.elbowExtension, uniquingKeysWith: max)
            stats.reachHeight.merge(session.reachHeight, uniquingKeysWith: max)
            stats.reachArea.merge(session.reachArea, uniquingKeysWith: max)
            stats.gripCycles.merge(session.gripCycles, uniquingKeysWith: +)
            painting.merge(session.pinchSeconds, uniquingKeysWith: +)
            stats.maxTrunkLean = max(stats.maxTrunkLean, session.maxTrunkLean)
            stats.duration += session.duration
            for (i, hundredths) in session.heatmap.enumerated() where i < stats.heatmap.count {
                stats.heatmap[i] += Double(hundredths) / 100
            }
        }
        let total = painting.values.reduce(0, +)
        if total > 0 {
            stats.dominance = painting.mapValues { $0 / total }
        }
        return stats
    }
}
