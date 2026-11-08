//
//  TimelapseRecorder.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import QuartzCore
import simd

// Writes down every dab of paint while the child paints; it runs on every frame, so it only builds a value and appends it.
final class TimelapseRecorder {
    private let clock: () -> Double
    private var recording = StrokeRecording()
    private var start: Double?

    init(clock: @escaping () -> Double = CACurrentMediaTime) {
        self.clock = clock
    }

    // Takes the same numbers the canvas gives the paint layer: dab k gets seed + k * 5.1 and the stroke shares seed.
    func record(dabs: [BrushDab], color: SIMD3<Float>, ncaModel: Int, seed: Float, brush: CritterKind) {
        guard !dabs.isEmpty else { return }
        let t = elapsed()
        for (k, dab) in dabs.enumerated() {
            recording.append(.dab(RecordedDab(t: t, from: dab.from, to: dab.to, radius: dab.radius, speed: dab.speed,
                                              color: color, seed: seed + Float(k) * 5.1, strokeSeed: seed,
                                              style: dab.style, drag: dab.drag, ncaModel: ncaModel, brush: brush)))
        }
    }

    // Forgets everything, for a fresh canvas.
    func reset() {
        recording = StrokeRecording()
        start = nil
    }

    // A copy of everything so far; nil when nothing was painted.
    func snapshot() -> StrokeRecording? {
        recording.isEmpty ? nil : recording
    }

    private func elapsed() -> Double {
        let now = clock()
        let origin = start ?? now
        start = origin
        return now - origin
    }
}
