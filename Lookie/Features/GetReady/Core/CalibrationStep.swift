//
//  CalibrationStep.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The parts of calibration in order: the eye opens, stand in place, catch the brushes, squeeze them, count down.
nonisolated enum CalibrationStep: Equatable, Sendable {
    case opening
    case finding
    case catching
    case squeezing
    case countdown(Int)
    case done

    // The hat and the brushes only show once the iPad has found the child.
    var showsGear: Bool {
        switch self {
        case .catching, .squeezing, .countdown, .done: true
        case .opening, .finding: false
        }
    }
}
