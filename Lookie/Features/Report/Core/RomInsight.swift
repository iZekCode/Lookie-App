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
        case limited, fair, functional, high
    }

    // Below this many degrees the arm is limited: not lifting past 90 degrees is the clinical sign of lost abduction.
    static let fairFrom = 90.0
    // From this many degrees the lift is enough for daily life (Namdari 2012: 128 plus or minus 7.9 degrees).
    static let functionalFrom = 130.0
    // From this many degrees the lift matches the average active abduction of a healthy adult.
    static let highFrom = 150.0
    // Arms apart by at least this many degrees count as one being higher; it is above the 8 to 12 degrees a goniometer can tell apart.
    static let gap = 15.0

    // The higher of the two arms decides the level.
    let level: Level
    // The arm that went clearly higher; nil when both are alike or only one was measured.
    let higher: Side?

    // Nil when no arm was measured.
    init?(degrees: [Side: Double]) {
        guard let best = degrees.values.max() else { return nil }
        level = switch best {
        case ..<Self.fairFrom: .limited
        case ..<Self.functionalFrom: .fair
        case ..<Self.highFrom: .functional
        default: .high
        }
        if let left = degrees[.left], let right = degrees[.right], abs(left - right) >= Self.gap {
            higher = left > right ? .left : .right
        } else {
            higher = nil
        }
    }
}
