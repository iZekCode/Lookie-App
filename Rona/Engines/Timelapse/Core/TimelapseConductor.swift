//
//  TimelapseConductor.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The clock of one replay: waits for the next sixteenth note of the music, then counts replay time and hands out each note once.
nonisolated final class TimelapseConductor {
    nonisolated enum Phase: Equatable { case waitingForBeat, playing, finished }

    private static let beatPatience = 0.3

    private let timeline: ReplayTimeline
    private let notes: [ReplayNote]
    private(set) var phase: Phase = .finished
    private(set) var replayTime: Double = 0
    private var nextNote = 0
    private var startStep = 0
    private var waited = 0.0

    init(timeline: ReplayTimeline, notes: [ReplayNote]) {
        self.timeline = timeline
        self.notes = notes
    }

    // Starts, or restarts; an empty replay finishes at once.
    func start(beat: Double) {
        replayTime = 0
        nextNote = 0
        waited = 0
        startStep = Self.step(of: beat)
        phase = timeline.duration > 0 ? .waitingForBeat : .finished
    }

    // Moves time on and returns the notes whose moment passed.
    func advance(dt: Double, beat: Double) -> [ReplayNote] {
        switch phase {
        case .finished:
            return []
        case .waitingForBeat:
            waited += dt
            if Self.step(of: beat) > startStep || waited >= Self.beatPatience { phase = .playing }
            return []
        case .playing:
            replayTime = min(replayTime + dt, timeline.duration)
            var due: [ReplayNote] = []
            while nextNote < notes.count, notes[nextNote].time <= replayTime {
                due.append(notes[nextNote])
                nextNote += 1
            }
            if replayTime >= timeline.duration { phase = .finished }
            return due
        }
    }

    // Jumps to the end with no more notes.
    func skip() {
        replayTime = timeline.duration
        nextNote = notes.count
        phase = .finished
    }

    // Stops for good because the page is closing.
    func cancel() {
        nextNote = notes.count
        phase = .finished
    }

    private static func step(of beat: Double) -> Int { Int((beat * 4).rounded(.down)) }
}
