//
//  CalibrationCritter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import simd

// One animal playing in calibration: it flies free until a hand catches it, then it rides on that hand and pours paint while the hand is a fist.
nonisolated struct CalibrationCritter: Equatable, Sendable {
    let kind: CritterKind
    var wander: CritterWander
    var position: SIMD2<Float>
    var isHeld = false
    var isFist = false
    var lastSeen: TimeInterval = 0
    var fistFrames = 0
    var hasPoured = false

    var isPouring: Bool { isHeld && fistFrames >= CalibrationFlow.fistFramesNeeded }

    init(kind: CritterKind, start: SIMD2<Float>, using generator: inout some RandomNumberGenerator) {
        self.kind = kind
        position = start
        wander = CritterWander(start: start, using: &generator)
    }

    // Lets go of the animal where it is, and it flies on from there.
    mutating func drop(using generator: inout some RandomNumberGenerator) {
        isHeld = false
        isFist = false
        fistFrames = 0
        wander.resume(at: position, using: &generator)
    }
}
