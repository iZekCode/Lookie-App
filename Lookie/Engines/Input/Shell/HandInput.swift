//
//  HandInput.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import QuartzCore
import simd

// Turns camera readings into two smooth hands that move without lag.
final class HandInput {
    struct Tracked {
        let id: Int
        var slot: Int
        var poseFilter = PoseFilter(pose: .open)
        var pose: HandPose { poseFilter.pose }
        var filter = OneEuroFilter2D(minCutoff: 1.2, beta: 0.7, derivativeCutoff: 1.2)
        var palmImage: SIMD2<Float> = .zero
        var palmVelocity: SIMD2<Float> = .zero
        var hasPalm = false
        var target: SIMD2<Float> = .zero
        var targetVelocity: SIMD2<Float> = .zero
        var lastSample: Double = 0
        var cursor: SIMD2<Float> = .zero
        var previousCursor: SIMD2<Float> = .zero
        var hasCursor = false
    }

    static let reachMin = SIMD2<Float>(0.08, 0.08)
    static let reachMax = SIMD2<Float>(0.92, 0.86)

    private(set) var tracked: [Tracked] = []
    private var nextID = 1

    private func viewUV(fromImage p: SIMD2<Float>) -> SIMD2<Float> {
        (p - Self.reachMin) / (Self.reachMax - Self.reachMin)
    }

    func ingest(_ frame: HandFrame, now: Double = CACurrentMediaTime()) {
        let readings = frame.hands.compactMap { PalmReading($0, aspect: frame.imageAspect) }

        let seen = Array(readings.prefix(2))
        let costs = seen.map { reading in
            tracked.map { simd_distance(expectedPalm(of: $0, now: now), reading.palm) }
        }
        let matches = HandMatcher.assign(costs: costs, limit: 0.35)
        for (reading, match) in zip(seen, matches) {
            if let i = match {
                update(&tracked[i], with: reading, now: now)
            } else if tracked.count < 2 {
                let uv = viewUV(fromImage: reading.palm)
                let placement = HandSlots.place(newX: uv.x, existing: tracked.first.map { (slot: $0.slot, x: $0.target.x) })
                if placement.existingMoves { tracked[0].slot = 1 - tracked[0].slot }
                var hand = Tracked(id: nextID, slot: placement.slot)
                nextID += 1
                hand.poseFilter = PoseFilter(pose: reading.extendedFingers == 0 ? .fist : .open)
                update(&hand, with: reading, now: now)
                tracked.append(hand)
            }
        }
        tracked.removeAll { now - $0.lastSample > 0.6 }
    }

    // Where a followed hand should be by now, judged from how it was moving, so two hands passing each other are not mixed up.
    private func expectedPalm(of hand: Tracked, now: Double) -> SIMD2<Float> {
        let ahead = Float(min(max(now - hand.lastSample, 0), 0.15))
        return hand.palmImage + hand.palmVelocity * ahead
    }

    private func update(_ hand: inout Tracked, with reading: PalmReading, now: Double) {
        let dt = Float(min(max(now - hand.lastSample, 1.0 / 120.0), 0.1))
        hand.poseFilter.feed(reading)
        let filtered = hand.filter.filter(reading.palm, dt: dt)
        let span = Self.reachMax - Self.reachMin
        if hand.hasPalm {
            var moving = (reading.palm - hand.palmImage) / dt
            let speed = simd_length(moving)
            if speed > 4 { moving *= 4 / speed }
            hand.palmVelocity = hand.palmVelocity * 0.4 + moving * 0.6
        }
        hand.hasPalm = true
        hand.palmImage = reading.palm
        hand.target = viewUV(fromImage: filtered)
        let v = hand.filter.velocity / span
        let speed = simd_length(v)
        hand.targetVelocity = speed > 6 ? v * (6 / speed) : v
        hand.lastSample = now
    }

    // Forgets all hands, so nothing keeps painting from an old position.
    func reset() { tracked.removeAll() }

    // Moves each hand smoothly every frame and guesses ahead a little to hide camera delay.
    func advance(dt: Float, now: Double) -> [HandState] {
        var states: [HandState] = []
        let follow = 1 - exp(-dt * 22)
        for i in tracked.indices {
            var hand = tracked[i]
            let age = Float(now - hand.lastSample)
            let tracking = age < 0.25
            let lead: Float = tracking ? min(age, 0.06) + 0.02 : 0
            let target = hand.target + hand.targetVelocity * lead
            if !hand.hasCursor {
                hand.cursor = target
                hand.previousCursor = target
                hand.hasCursor = true
            }
            hand.previousCursor = hand.cursor
            hand.cursor += (target - hand.cursor) * follow
            tracked[i] = hand
            states.append(HandState(slot: hand.slot, pose: hand.pose, position: hand.cursor,
                                    velocity: (hand.cursor - hand.previousCursor) / max(dt, 1e-4),
                                    tracking: tracking))
        }
        return states
    }
}
