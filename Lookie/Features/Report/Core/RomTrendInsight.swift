//
//  RomTrendInsight.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// Whether one arm is lifting higher, about the same or lower over a date range, comparing the median of the first half of the measured days with the median of the second half.
nonisolated struct RomTrendInsight: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        case up, steady, down
    }

    // A change smaller than this many degrees counts as steady: a goniometer cannot tell 8 to 12 degrees apart, and camera pose estimation is off by less than 10 degrees (RMSE).
    static let threshold = 10.0
    // Each half needs this many measured days, so one odd day cannot decide the trend.
    static let minimumPerHalf = 3

    let direction: Direction
    // The change in whole degrees, always zero or more.
    let degrees: Int

    // Nil when that arm has fewer than three measured days in each half.
    init?(points: [OverallReport.RomPoint], side: Side) {
        let values = points.compactMap { side == .left ? $0.left : $0.right }
        guard values.count >= 2 * Self.minimumPerHalf else { return nil }
        let half = values.count / 2
        let change = Self.median(values.suffix(half)) - Self.median(values.prefix(half))
        degrees = Int(abs(change).rounded())
        direction = abs(change) < Self.threshold ? .steady : (change > 0 ? .up : .down)
    }

    private static func median(_ values: ArraySlice<Double>) -> Double {
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
