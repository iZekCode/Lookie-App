//
//  RomTrendInsight.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// Whether one arm is lifting higher, about the same or lower over a date range, comparing the first half of the measured days with the second half.
nonisolated struct RomTrendInsight: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        case up, steady, down
    }

    // A change smaller than this many degrees counts as steady.
    static let threshold = 5.0

    let direction: Direction
    // The change in whole degrees, always zero or more.
    let degrees: Int

    // Nil when that arm has fewer than two measured days.
    init?(points: [OverallReport.RomPoint], side: Side) {
        let values = points.compactMap { side == .left ? $0.left : $0.right }
        guard values.count >= 2 else { return nil }
        let half = values.count / 2
        let before = Self.average(values.prefix(half)), after = Self.average(values.suffix(half))
        let change = after - before
        degrees = Int(abs(change).rounded())
        direction = abs(change) < Self.threshold ? .steady : (change > 0 ? .up : .down)
    }

    private static func average(_ values: ArraySlice<Double>) -> Double {
        values.reduce(0, +) / Double(values.count)
    }
}
