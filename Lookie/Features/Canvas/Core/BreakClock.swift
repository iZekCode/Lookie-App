//
//  BreakClock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Counts how long a child has been painting and says when it is time for a gentle break; the rest has its own length.
nonisolated struct BreakClock: Equatable {
    static let paintingLimit: TimeInterval = 15 * 60 // 15 minutes of plays
    static let restLength: TimeInterval = 2 * 60

    var limit: TimeInterval = BreakClock.paintingLimit
    private(set) var painted: TimeInterval = 0

    // Adds painting time and tells whether the limit was just reached.
    mutating func advance(by seconds: TimeInterval) -> Bool {
        guard seconds > 0, painted < limit else { return false }
        painted += seconds
        return painted >= limit
    }

    // Starts counting again after a break.
    mutating func reset() { painted = 0 }

    // Whole seconds left of a rest that ends at `end`, never below zero.
    static func secondsLeft(until end: Date, now: Date) -> Int {
        max(Int(end.timeIntervalSince(now).rounded(.up)), 0)
    }

    // How far a rest has gone, from 0 to 1.
    static func restProgress(secondsLeft: Int) -> Double {
        1 - min(max(Double(secondsLeft) / restLength, 0), 1)
    }
}
