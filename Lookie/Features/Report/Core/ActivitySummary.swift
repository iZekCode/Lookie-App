//
//  ActivitySummary.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The movement numbers of one painting, or the average of several paintings; the PDF report is written from it.
nonisolated struct ActivitySummary: Equatable, Sendable {
    let duration: TimeInterval
    let dominance: [Side: Double]
    let romDegrees: [Side: Double]
    let heatmap: [Double]?
    let sideHeatmaps: [Side: [Double]]
    let pathAccuracy: Double?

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

        pathAccuracy = Self.mean(sessions.compactMap(\.stats.pathAccuracy))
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
