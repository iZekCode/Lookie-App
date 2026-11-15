//
//  RomInsight.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// What the highest arm lifts of one painting mean for a parent: how high the arms went, and whether one arm went clearly higher.
nonisolated struct RomInsight: Equatable, Sendable {
    enum Level: Equatable, Sendable {
        case low, good, high
    }

    // Arms apart by at least this many degrees count as one being higher.
    static let gap = 15.0

    // The higher of the two arms decides the level.
    let level: Level
    // The arm that went clearly higher; nil when both are alike or only one was measured.
    let higher: Side?

    // Nil when no arm was measured.
    init?(degrees: [Side: Double]) {
        guard let best = degrees.values.max() else { return nil }
        level = best < 90 ? .low : (best < 150 ? .good : .high)
        if let left = degrees[.left], let right = degrees[.right], abs(left - right) >= Self.gap {
            higher = left > right ? .left : .right
        } else {
            higher = nil
        }
    }
}
