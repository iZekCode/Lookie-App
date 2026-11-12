//
//  BrushSamplesTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import Testing
@testable import Rona

struct BrushSamplesTests {
    private let rate: Float = 48_000

    // A steady hiss with louder bursts at the given seconds.
    private func hiss(seconds: Float, bursts: [Float]) -> [Float] {
        let count = Int(seconds * rate)
        var seed: UInt32 = 7
        var out = [Float](repeating: 0, count: count)
        for i in 0..<count {
            seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
            out[i] = (Float(seed % 2000) / 1000 - 1) * 0.01
        }
        for time in bursts {
            let start = Int(time * rate)
            for i in start..<min(start + Int(0.05 * rate), count) { out[i] *= 8 }
        }
        return out
    }

    @Test func findsTheBitesAndStartsThemNearTheirBeginning() {
        let samples = hiss(seconds: 3, bursts: [0.5, 1.2, 2.1])
        let onsets = BrushSamples.onsets(in: samples, sampleRate: rate)
        #expect(onsets.count == 3)
        for (found, expected) in zip(onsets, [0.5, 1.2, 2.1]) {
            #expect(found > Int((Float(expected) - 0.1) * rate))
            #expect(found < Int((Float(expected) + 0.05) * rate))
        }
    }

    @Test func aSteadyHissHasNoBites() {
        #expect(BrushSamples.onsets(in: hiss(seconds: 3, bursts: []), sampleRate: rate).isEmpty)
    }

    @Test func quietRecordingsAreBroughtUpToAnEvenLevel() {
        let quiet = BrushSamples(mono: hiss(seconds: 2, bursts: []).map { $0 * 4 }, sampleRate: rate)
        let energy = quiet.samples.reduce(Float(0)) { $0 + $1 * $1 } / Float(quiet.samples.count)
        #expect(abs(energy.squareRoot() - BrushSamples.targetLevel) < 0.02)
    }

    @Test func silenceStaysSilentAndTooShortRecordingsHaveNoBites() {
        let silent = BrushSamples(mono: [Float](repeating: 0, count: 1000), sampleRate: rate)
        #expect(silent.samples.allSatisfy { $0 == 0 })
        #expect(silent.onsets.isEmpty)
    }

    @Test func theShippedRecordingHasSeveralBites() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Rona/Resources/Sound/sound_brush.mp3")
        let samples = try #require(BrushSound.decode(url))
        #expect(samples.samples.count > Int(samples.sampleRate))
        #expect(samples.onsets.count >= 3)
    }
}
