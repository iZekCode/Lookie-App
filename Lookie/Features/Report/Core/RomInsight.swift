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

    static let fairFrom = 90.0
    static let functionalFrom = 130.0
    static let highFrom = 150.0
    static let gap = 15.0

    let level: Level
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
