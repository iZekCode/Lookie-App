//
//  NoteComposer.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Turns a recording into music: a note per stroke on each beat of the tune, higher on the canvas means a higher note.
nonisolated enum NoteComposer {
    static let stepSeconds: Double = 60 / BeatClock.bpm / 4
    static let maxNotesPerStep = 3
    static let fastSpeed: Float = 2.5

    private struct Burst {
        var brush: CritterKind
        var length: Float = 0
        var x: Float = 0
        var y: Float = 0
        var speed: Float = 0
        var count: Float = 0
    }

    // The notes of a whole recording, earliest first.
    static func compose(_ recording: StrokeRecording, timeline: ReplayTimeline) -> [ReplayNote] {
        guard timeline.duration > 0 else { return [] }
        let size = CanvasLayout.canvasSize
        func pan(_ x: Float) -> Float { min(max(x / (size.x / 2), -1), 1) }

        var bursts: [Int: [Float: Burst]] = [:]
        var poofs: [Int: Float] = [:]
        for event in recording.events {
            let step = Int((timeline.replayTime(forRecorded: event.t) / stepSeconds).rounded(.down))
            switch event {
            case .dab(let dab):
                guard dab.style.blend <= 0.5 else { continue }
                var burst = bursts[step]?[dab.strokeSeed] ?? Burst(brush: dab.brush)
                burst.length += simd_distance(dab.from, dab.to)
                burst.x += dab.to.x
                burst.y += dab.to.y
                burst.speed += dab.speed
                burst.count += 1
                bursts[step, default: [:]][dab.strokeSeed] = burst
            case .erase(let erase):
                if poofs[step] == nil { poofs[step] = erase.center.x }
            }
        }

        var notes: [ReplayNote] = []
        for step in Set(bursts.keys).union(poofs.keys) {
            let start = Double(step) * stepSeconds
            var candidates: [(weight: Float, seed: Float, notes: [ReplayNote])] = []
            if let x = poofs[step] {
                candidates.append((.infinity, -.infinity, [ReplayNote(time: start, pitch: 0, pan: pan(x), voice: .poof)]))
            }
            for (seed, burst) in bursts[step] ?? [:] {
                let pitch = min(max((burst.y / burst.count - CanvasLayout.canvasCenter.y) / size.y + 0.5, 0), 1)
                let voice = ReplayNote.Voice.note(NoteTimbre(brush: burst.brush))
                var played = [ReplayNote(time: start, pitch: pitch, pan: pan(burst.x / burst.count), voice: voice)]
                if burst.speed / burst.count > fastSpeed {
                    played.append(ReplayNote(time: start + stepSeconds / 2, pitch: min(pitch + 1 / 9, 1),
                                             pan: played[0].pan, voice: voice))
                }
                candidates.append((burst.length, seed, played))
            }
            candidates.sort { ($0.weight, $1.seed) > ($1.weight, $0.seed) }
            for candidate in candidates.prefix(maxNotesPerStep) { notes += candidate.notes }
        }
        return notes.sorted { $0.time < $1.time }
    }
}
