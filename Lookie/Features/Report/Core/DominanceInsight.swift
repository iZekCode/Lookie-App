//
//  DominanceInsight.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// What the hand shares mean for a parent: both hands used about the same, leaning to one hand, or mostly one hand.
nonisolated enum DominanceInsight: Equatable, Sendable {
    case balanced
    case leaning(Side)
    case strong(Side)

    // Nil when no hand painted.
    init?(dominance: [Side: Double]) {
        guard !dominance.isEmpty else { return nil }
        let left = dominance[.left] ?? 0, right = dominance[.right] ?? 0
        let side: Side = left >= right ? .left : .right
        let share = max(left, right)
        if share < 0.55 {
            self = .balanced
        } else if share < 0.70 {
            self = .leaning(side)
        } else {
            self = .strong(side)
        }
    }
}
