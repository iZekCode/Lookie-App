//
//  CalibrationStep.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The parts of calibration in order: the eye opens, sit or stand in place, catch two animals, fill the bucket with fists, open the hands, count down.
nonisolated enum CalibrationStep: Equatable, Sendable {
    case opening
    case finding
    case catching
    case filling
    case releasing
    case countdown(Int)
    case done

    var showsHat: Bool { self != .opening }

    var showsAnimals: Bool {
        switch self {
        case .catching, .filling, .releasing: true
        case .opening, .finding, .countdown, .done: false
        }
    }

    var showsBodyGuide: Bool { self == .opening || self == .finding }

    var showsBucket: Bool {
        switch self {
        case .filling, .releasing, .countdown: true
        case .opening, .finding, .catching, .done: false
        }
    }
}
