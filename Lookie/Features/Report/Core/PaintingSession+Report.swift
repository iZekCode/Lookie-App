//
//  PaintingSession+Report.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation

// The numbers the report shows for one painting: which hand did more, and where the hands painted.
nonisolated extension PaintingSession {
    // Each hand's share of the fist time (the shares add up to 1); empty when no hand painted.
    var dominance: [Side: Double] {
        let total = stats.pinchSeconds.values.reduce(0, +)
        guard total > 0 else { return [:] }
        return stats.pinchSeconds.mapValues { $0 / total }
    }

    // Seconds of painting per canvas cell for both hands (`side` nil) or one; nil when that data was not saved.
    func heatmap(side: Side?) -> [Double]? {
        let source: [UInt16]?
        if let side { source = stats.sideHeatmaps[side] } else { source = stats.heatmap }
        let count = SessionStats.heatmapColumns * SessionStats.heatmapRows
        guard let source else { return nil }
        return (0..<count).map { $0 < source.count ? Double(source[$0]) / 100 : 0 }
    }
}
