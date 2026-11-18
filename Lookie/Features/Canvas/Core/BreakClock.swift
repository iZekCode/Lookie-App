//
//  BreakClock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Counts how long a child has been painting and says when it is time for a gentle break; the rest has its own length.
nonisolated struct BreakClock: Equatable {
    static let paintingLimit: TimeInterval = 15 * 60
    static let restLength: TimeInterval = 2 * 60

    var limit: TimeInterval = BreakClock.paintingLimit
    private(set) var painted: TimeInterval = 0

    mutating func advance(by seconds: TimeInterval) -> Bool {
        guard seconds > 0, painted < limit else { return false }
        painted += seconds
        return painted >= limit
    }

    mutating func reset() { painted = 0 }

    static func secondsLeft(until end: Date, now: Date) -> Int {
        max(Int(end.timeIntervalSince(now).rounded(.up)), 0)
    }

    static func restProgress(secondsLeft: Int) -> Double {
        1 - min(max(Double(secondsLeft) / restLength, 0), 1)
    }
}
