//
//  BrushSamples.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation

// The recorded brush strokes as one list of numbers, made louder to an even level, plus the spots where a new stroke bites in.
nonisolated struct BrushSamples: Sendable {
    let samples: [Float]
    let sampleRate: Float
    let onsets: [Int]

    static let targetLevel: Float = 0.12
    static let maxBoost: Float = 8

    init(mono: [Float], sampleRate: Float) {
        let found = Self.onsets(in: mono, sampleRate: sampleRate)
        let energy = mono.reduce(Float(0)) { $0 + $1 * $1 } / Float(max(mono.count, 1))
        let rms = energy.squareRoot()
        let boost = rms > 1e-6 ? min(Self.targetLevel / rms, Self.maxBoost) : 1
        self.samples = mono.map { $0 * boost }
        self.sampleRate = sampleRate
        self.onsets = found
    }

    // Starts of the loud bites: peaks of the 10 ms loudness that stand well above the usual level, each started a little early.
    static func onsets(in mono: [Float], sampleRate: Float) -> [Int] {
        let hop = max(Int(sampleRate * 0.01), 1)
        let frames = mono.count / hop
        guard frames > 12 else { return [] }
        var loudness = [Float](repeating: 0, count: frames)
        for f in 0..<frames {
            var sum: Float = 0
            for i in (f * hop)..<((f + 1) * hop) { sum += mono[i] * mono[i] }
            loudness[f] = (sum / Float(hop)).squareRoot()
        }
        let usual = loudness.sorted()[frames / 2]
        let lead = Int(sampleRate * 0.03)
        var starts: [Int] = []
        for f in 0..<frames {
            let from = max(0, f - 5), to = min(frames - 1, f + 5)
            guard loudness[f] > usual * 1.8, loudness[f] == loudness[from...to].max() else { continue }
            let start = max(0, f * hop - lead)
            if let last = starts.last, start - last < hop * 20 { continue }
            starts.append(start)
        }
        return starts
    }
}
