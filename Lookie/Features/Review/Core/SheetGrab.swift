//
//  SheetGrab.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// One fist holding the sheet: a small patch of paint under the hand comes along, the rest stays put.
nonisolated struct SheetGrab {
    var slot: Int
    var grabNode: Int
    var previous: SIMD2<Float>
    var anchor: SIMD2<Float>
    var targets: [SIMD2<Float>]

    static let sigma: Float = SheetSolver.size.x * 0.1
    static let minWeight: Float = 0.02
    static let reach: Float = 0.8
    static let stiffness: Float = 0.3
    static let followRate: Float = 9

    // Catches the sheet near a point, or gives nothing when the fist is too far off the sheet.
    static func make(slot: Int, at point: SIMD2<Float>, solver: SheetSolver) -> SheetGrab? {
        let grabNode = solver.nearestNode(to: point)
        guard simd_distance(solver.position(grabNode), point) <= reach else { return nil }
        return SheetGrab(slot: slot, grabNode: grabNode, previous: point, anchor: point,
                         targets: (0..<solver.count).map(solver.position))
    }

    // Lets the held point catch up with the hand a little late, so the paint feels heavy.
    mutating func follow(_ hand: SIMD2<Float>, dt: Float) {
        anchor += (hand - anchor) * (1 - exp(-dt * Self.followRate))
    }

    // Moves the patch by this frame's hand step and pins the touched grid points to their new spots.
    mutating func apply(to solver: SheetSolver) {
        let step = anchor - previous
        previous = anchor
        for i in targets.indices {
            let s = simd_distance(targets[i], anchor - step) / Self.sigma
            let w = exp(-s * s)
            guard w > Self.minWeight else {
                targets[i] = solver.position(i)
                continue
            }
            targets[i] += step * w
            solver.pin(i, to: targets[i], weight: w * Self.stiffness)
        }
    }
}
