//
//  CalibrationCritter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import simd

// One animal playing in calibration: it flies free until a hand catches it, then it rides on that hand and pours paint into the bucket on its side while the hand is a fist.
nonisolated struct CalibrationCritter: Equatable, Sendable {
    let kind: CritterKind
    var wander: CritterWander
    var position: SIMD2<Float>
    var isHeld = false
    var isFist = false
    var lastSeen: TimeInterval = 0
    var fistFrames = 0
    var hasPoured = false
    // Which bucket it pours into (0 is the left one on the picture, 1 the right one); set when it is caught and cleared when it is dropped.
    var bucket: Int?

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
        bucket = nil
        wander.resume(at: position, using: &generator)
    }
}
