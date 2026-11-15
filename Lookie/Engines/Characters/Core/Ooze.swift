//
//  Ooze.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The rules for paint oozing out of the ladybug's legs when it holds still: when it starts, how fast it grows and how much paint flows.
nonisolated enum Ooze {
    // Holding still this long (seconds) starts the paint oozing; it keeps growing for `growth` seconds.
    static let delay: Float = 0.15
    static let growth: Float = 3
    // How fast the oozing paint flows outward (world units per second).
    static let speed: Float = 0.36
    // Wiping faster than this gathers every limb into one trailing bundle; slower than `stillSpeed` counts as holding still.
    static let trailSpeed: ClosedRange<Float> = 0.35...1.4
    static let stillSpeed: Float = 0.2

    // How long the critter has held still while pressing, after this frame.
    static func holdTime(after previous: Float, pressing: Bool, planarSpeed: Float, dt: Float) -> Float {
        if !pressing || planarSpeed > trailSpeed.lowerBound { return 0 }
        return planarSpeed < stillSpeed ? previous + dt : previous
    }

    // How long it has held still as 0 to 1 (nil before the oozing starts).
    static func progress(holdTime: Float) -> Float? {
        holdTime > delay ? min((holdTime - delay) / growth, 1) : nil
    }

    // How strongly the paint flows, 0 to 1, easing in once the delay has passed.
    static func flow(holdTime: Float) -> Float {
        smoothStep(delay, delay + 0.35, holdTime)
    }

    // How many seconds the oozing has been growing, capped at `growth`.
    static func swell(holdTime: Float) -> Float {
        min(max(holdTime - delay, 0), growth)
    }

    // How much paint one dab lays while oozing: it keeps welling up the longer you hold.
    static func amount(flow: Float, swell: Float) -> Float {
        0.12 + 0.18 * flow + 0.05 * swell
    }
}
