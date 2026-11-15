//
//  BeatClock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Counts the sixteenth notes of the music sample by sample, so every note lands exactly on time, and tells animations the beat.
nonisolated struct BeatClock {
    static let bpm: Double = 104

    let samplesPerStep: Double
    private(set) var step = 0            // sixteenth within the bar, 0 to 15
    private(set) var bar = 0
    private(set) var totalSteps: Double = 0
    private var stepClock: Double

    init(sampleRate: Float) {
        samplesPerStep = Double(sampleRate) * 60 / Self.bpm / 4
        stepClock = samplesPerStep   // first downbeat right away
    }

    // Musical time in beats (quarter notes) since the start, with the part of the beat that has passed.
    var beat: Double { (totalSteps - 1 + stepClock / samplesPerStep) / 4 }

    // Moves on by `frames` samples and calls `onStep` with the sample offset, step and bar of each sixteenth that begins.
    mutating func advance(frames: Int, onStep: (_ offset: Int, _ step: Int, _ bar: Int) -> Void) {
        for n in 0..<frames {
            stepClock += 1
            if stepClock >= samplesPerStep {
                stepClock -= samplesPerStep
                onStep(n, step, bar)
                step += 1
                totalSteps += 1
                if step == 16 {
                    step = 0
                    bar += 1
                }
            }
        }
    }
}
