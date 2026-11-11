//
//  GuidePacing.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation

// How patient the voice is. Distances are canvas units (the canvas is 6.4 by 4); times are seconds. Starting guesses to tune with real children.
nonisolated enum GuidePacing {
    static let hitRadius: Float = 0.45
    static let smallDistance: Float = 1.0
    static let smallRun: Float = 1.2
    static let startDelay: Float = 1.0
    static let settle: Float = 1.2
    static let baseGap: Float = 4.0
    static let baseStall: Float = 3.0
    static let progressStep: Float = 0.25
    static let praiseEvery: Float = 2.0
    static let almostAt: Float = 0.85
    static let lineDoneAt: Float = 0.9
    static let finishedAt: Float = 0.95
    static let sameDirectionWithin: Float = 9
    static let sidePan: Float = 0.8

    // A hand that often strays gets a wider path to count as "on the line".
    static func tolerance(strayRatio: Float) -> Float { 0.9 + min(max(strayRatio, 0), 1) }

    // A slow hand gets longer pauses between sentences; a quick one gets slightly shorter.
    static func patience(movingSpeed: Float) -> Float { min(1.7, max(0.9, 0.55 / max(movingSpeed, 0.1))) }
}
