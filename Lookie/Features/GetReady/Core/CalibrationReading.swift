//
//  CalibrationReading.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import simd

// What the camera sees in one moment, in the terms calibration cares about.
nonisolated struct CalibrationReading: Sendable {
    var inBand: Bool
    var allPartsSeen: Bool
    var head: SIMD2<Float>?
    var leftShoulder: SIMD2<Float>?
    var rightShoulder: SIMD2<Float>?
    var hands: [CalibrationHand]
    var aspect: Float
}
