//
//  Ooze.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The rules for paint oozing out of the ladybug's legs when it holds still: when it starts, how fast it grows and how much paint flows.
nonisolated enum Ooze {
    static let delay: Float = 0.15
    static let growth: Float = 3
    static let speed: Float = 0.36
    static let trailSpeed: ClosedRange<Float> = 0.35...1.4
    static let stillSpeed: Float = 0.2

    static func holdTime(after previous: Float, pressing: Bool, planarSpeed: Float, dt: Float) -> Float {
        if !pressing || planarSpeed > trailSpeed.lowerBound { return 0 }
        return planarSpeed < stillSpeed ? previous + dt : previous
    }

    static func progress(holdTime: Float) -> Float? {
        holdTime > delay ? min((holdTime - delay) / growth, 1) : nil
    }

    static func flow(holdTime: Float) -> Float {
        smoothStep(delay, delay + 0.35, holdTime)
    }

    static func swell(holdTime: Float) -> Float {
        min(max(holdTime - delay, 0), growth)
    }

    static func amount(flow: Float, swell: Float) -> Float {
        0.12 + 0.18 * flow + 0.05 * swell
    }
}
