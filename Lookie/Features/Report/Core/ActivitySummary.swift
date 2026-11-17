//
//  ActivitySummary.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The movement numbers of one painting, or the average of several paintings; the PDF report is written from it.
nonisolated struct ActivitySummary: Equatable, Sendable {
    // Painting time of one painting (the average when there are several).
    let duration: TimeInterval
    // Each hand's share of the fist time (the average of the paintings' shares); empty when no hand painted.
    let dominance: [Side: Double]
    // The highest arm lift of each hand (the average of the paintings that measured that hand).
    let romDegrees: [Side: Double]
    // Seconds of painting per canvas cell, for both hands together, as an average painting; nil when no painting saved a heatmap.
    let heatmap: [Double]?
    // The same per hand; a hand is left out when no painting saved its heatmap.
    let sideHeatmaps: [Side: [Double]]

    // Paintings made by touch have no stats and are simply not in `sessions`.
    init(sessions: [PaintingSession]) {
        duration = Self.mean(sessions.map(\.stats.duration)) ?? 0

        let shares = sessions.map(\.dominance).filter { !$0.isEmpty }
        dominance = Side.allCases.reduce(into: [:]) { result, side in
            if let share = Self.mean(shares.map { $0[side] ?? 0 }) { result[side] = share }
        }
        romDegrees = Side.allCases.reduce(into: [:]) { result, side in
            if let degrees = Self.mean(sessions.compactMap { $0.stats.romDegrees[side] }) { result[side] = degrees }
        }

        heatmap = Self.averaged(sessions.compactMap { $0.heatmap(side: nil) })
        sideHeatmaps = Side.allCases.reduce(into: [:]) { result, side in
            result[side] = Self.averaged(sessions.compactMap { $0.stats.sideHeatmaps[side] != nil ? $0.heatmap(side: side) : nil })
        }
    }

    private static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    private static func averaged(_ lists: [[Double]]) -> [Double]? {
        guard var sum = lists.first else { return nil }
        for list in lists.dropFirst() {
            for (i, value) in list.enumerated() where i < sum.count { sum[i] += value }
        }
        return sum.map { $0 / Double(lists.count) }
    }
}
