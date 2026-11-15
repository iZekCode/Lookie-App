//
//  ActivitySummary.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The movement numbers of one painting or of a whole day, merged from the stats of its paintings; the PDF report is written from it.
nonisolated struct ActivitySummary: Equatable, Sendable {
    // Painting time added up.
    let duration: TimeInterval
    // Each hand's share of the fist time; empty when no hand painted.
    let dominance: [Side: Double]
    // The highest arm lift of each hand.
    let romDegrees: [Side: Double]
    // Seconds of painting per canvas cell, for both hands together; nil when no painting saved a heatmap.
    let heatmap: [Double]?
    // The same per hand; a hand is left out when no painting saved its heatmap.
    let sideHeatmaps: [Side: [Double]]

    // Paintings made by touch have no stats and are simply not in `sessions`.
    init(sessions: [PaintingSession]) {
        duration = sessions.reduce(0) { $0 + $1.stats.duration }

        var fist: [Side: Double] = [:]
        var rom: [Side: Double] = [:]
        for session in sessions {
            fist.merge(session.stats.pinchSeconds, uniquingKeysWith: +)
            rom.merge(session.stats.romDegrees, uniquingKeysWith: max)
        }
        let total = fist.values.reduce(0, +)
        dominance = total > 0 ? fist.mapValues { $0 / total } : [:]
        romDegrees = rom

        heatmap = Self.summed(sessions.compactMap { $0.heatmap(side: nil) })
        sideHeatmaps = Side.allCases.reduce(into: [:]) { result, side in
            result[side] = Self.summed(sessions.compactMap { $0.stats.sideHeatmaps[side] != nil ? $0.heatmap(side: side) : nil })
        }
    }

    private static func summed(_ lists: [[Double]]) -> [Double]? {
        guard var sum = lists.first else { return nil }
        for list in lists.dropFirst() {
            for (i, value) in list.enumerated() where i < sum.count { sum[i] += value }
        }
        return sum
    }
}
