//
//  HandState.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import simd

// Only big, easy hand shapes: open or fist.
nonisolated enum HandPose: Equatable, Sendable {
    case open
    case fist
}

// One hand as the game sees it, placed on the screen; this is what every page reads.
nonisolated struct HandState: Sendable {
    var slot: Int
    var pose: HandPose
    var position: SIMD2<Float>
    var velocity: SIMD2<Float>
    var tracking: Bool
    var isPointer = false

    // A finger or Pencil touch acting as a hand (the left one unless told otherwise), always painting.
    static func pointer(at p: SIMD2<Float>, previous: SIMD2<Float>, dt: Float, slot: Int = 0) -> HandState {
        HandState(slot: slot, pose: .fist, position: p, velocity: (p - previous) / dt, tracking: true, isPointer: true)
    }
}
