//
//  HallWalk.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The camera walking along the row of paintings: where it stands, and a small head bob while it walks.
nonisolated struct HallWalk: Sendable {
    static let spacing: Float = 6
    static let baseDuration: Float = 1.2
    static let longestDuration: Float = 2.4

    private(set) var x: Float = 0
    private(set) var bob: Float = 0
    private(set) var index = 0
    private var from: Float = 0
    private var to: Float = 0
    private var time: Float = 0
    private var duration: Float = 0

    var isSettled: Bool { time >= duration }

    // Walks to the painting at `index`; a long jump walks a little longer, not in proportion. Without animation it jumps.
    mutating func go(to newIndex: Int, animated: Bool = true) {
        let steps = abs(newIndex - index)
        index = newIndex
        from = x
        to = Float(newIndex) * Self.spacing
        time = 0
        duration = animated && steps > 0 ? min(Self.baseDuration + 0.15 * Float(steps - 1), Self.longestDuration) : 0
        if duration == 0 {
            x = to
            bob = 0
        }
    }

    mutating func advance(dt: Float) {
        guard time < duration else { return }
        time = min(time + dt, duration)
        let t = time / duration
        let eased = t * t * (3 - 2 * t)
        x = from + (to - from) * eased
        bob = time >= duration ? 0 : abs(sin(t * .pi * 4)) * sin(t * .pi) * 0.06
    }
}
