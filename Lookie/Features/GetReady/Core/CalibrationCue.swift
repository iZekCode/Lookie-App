//
//  CalibrationCue.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// Small moments in calibration that deserve a sound.
nonisolated enum CalibrationCue: Equatable, Sendable {
    case found
    case caught
    case dropped
    case poured
    case filled
    case released
    case tick
}
