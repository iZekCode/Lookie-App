//
//  WingFlap.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The flap of the butterfly's wings: lazy at rest, fast while it paints, with a little extra pop on every beat.
nonisolated struct WingFlap: Sendable {
    static let restRate: Float = 5
    static let paintingRate: Float = 15

    private var rateSpring = Spring1(restRate)
    private(set) var phase: Float = 0
    private(set) var open: Float = 1

    var rate: Float { rateSpring.value }

    // 0 means wings folded edge-on, 1 means spread flat toward the viewer.
    mutating func step(painting: Bool, beatPulse: Float, dt: Float) {
        rateSpring.step(to: painting ? Self.paintingRate : Self.restRate, stiffness: 60, damping: 10, dt: dt)
        phase += rateSpring.value * dt
        open = min(max(0.5 + 0.5 * sin(phase) + beatPulse * 0.1, 0), 1)
    }
}
