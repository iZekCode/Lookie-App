//
//  CalibrationHand.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import simd

// One hand the calibration can see: where it is on the camera picture and whether it is a fist.
nonisolated struct CalibrationHand: Equatable, Sendable {
    var position: SIMD2<Float>
    var isFist: Bool

    static let sameHandDistance: Float = 0.12

    // Palms from the hand camera come first; a wrist from the body camera fills in a hand that is too far to read, never more than two.
    static func spots(palms: [CalibrationHand], wrists: [SIMD2<Float>], aspect: Float) -> [CalibrationHand] {
        var spots = Array(palms.prefix(2))
        for wrist in wrists where spots.count < 2 {
            let isNew = spots.allSatisfy { distance($0.position, wrist, aspect: aspect) > sameHandDistance }
            if isNew { spots.append(CalibrationHand(position: wrist, isFist: false)) }
        }
        return spots
    }

    // Distance in picture heights, so left-right and up-down count the same on a wide picture.
    static func distance(_ a: SIMD2<Float>, _ b: SIMD2<Float>, aspect: Float) -> Float {
        simd_length((a - b) * SIMD2(aspect, 1))
    }
}
