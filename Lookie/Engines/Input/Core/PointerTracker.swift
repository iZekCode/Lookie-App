//
//  PointerTracker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import simd

// Turns finger or Pencil touches into painting hands (up to two, one per character), for when the camera is off or as well as it.
nonisolated struct PointerTracker: Sendable {
    private struct Finger {
        var slot: Int
        var position: SIMD2<Float>
        var previous: SIMD2<Float>
    }

    private var fingers: [Int: Finger] = [:]
    private var lastFrame: Double?

    var isTouching: Bool { !fingers.isEmpty }

    // A finger touched or moved; touches outside the area stick to its edge. The first finger steers the left character and the next one the right character; a third finger is ignored.
    mutating func touch(id: Int, at uv: SIMD2<Float>) {
        let p = simd_clamp(uv, SIMD2<Float>(repeating: 0), SIMD2<Float>(repeating: 1))
        if fingers[id] != nil {
            fingers[id]?.position = p
            return
        }
        let used = Set(fingers.values.map(\.slot))
        guard let slot = [0, 1].first(where: { !used.contains($0) }) else { return }
        fingers[id] = Finger(slot: slot, position: p, previous: p)
    }

    mutating func lift(id: Int) {
        fingers[id] = nil
        if fingers.isEmpty { lastFrame = nil }
    }

    mutating func liftAll() {
        fingers.removeAll()
        lastFrame = nil
    }

    // The touch hands for this frame, one per finger on the screen.
    mutating func hands(now: Double) -> [HandState] {
        guard !fingers.isEmpty else { return [] }
        let dt = Float(max(now - (lastFrame ?? now - 1.0 / 60), 1.0 / 240))
        var states: [HandState] = []
        for id in fingers.keys {
            guard let finger = fingers[id] else { continue }
            states.append(.pointer(at: finger.position, previous: finger.previous, dt: dt, slot: finger.slot))
            fingers[id]?.previous = finger.position
        }
        lastFrame = now
        return states.sorted { $0.slot < $1.slot }
    }
}
