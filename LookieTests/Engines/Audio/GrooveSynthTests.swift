//
//  GrooveSynthTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct GrooveSynthTests {
    private static let rate: Float = 48_000

    private func peak(of audio: (left: [Float], right: [Float])) -> Float {
        var peak: Float = 0
        for i in 0..<audio.left.count {
            let l = audio.left[i], r = audio.right[i]
            guard l.isFinite, r.isFinite else { return .infinity }
            peak = max(peak, abs(l), abs(r))
        }
        return peak
    }

    @Test func gardenTuneUsesTheGardenTempo() {
        #expect(BeatClock.bpm == 104)
    }

    @Test func gardenTuneIsAudibleAndBounded() {
        let bars = 8
        let frames = Int(Self.rate * Float(bars * 4) * 60 / Float(BeatClock.bpm))
        for energy: Float in [0, 1] {
            let synth = GrooveSynth(sampleRate: Self.rate)
            let p = peak(of: synth.renderOffline(frames: frames, targetEnergy: energy))
            #expect(p > 0.05 && p < 0.95, "energy \(energy) peak \(p)")
        }
    }

    @Test func beatClockAdvances() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        _ = synth.renderOffline(frames: Int(Self.rate * 4))
        #expect(abs(synth.beat - 4 * BeatClock.bpm / 60) < 0.1)
    }

    @Test func sillyTuneStillPlays() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        let p = peak(of: synth.renderOffline(frames: Int(Self.rate * 6), tune: .silly))
        #expect(p > 0.05 && p < 0.95)
    }

    @Test func mutedMusicIsSilentButTheBeatRunsOn() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        let audio = synth.renderOffline(frames: Int(Self.rate * 4), musicOn: false)
        #expect(peak(of: audio) == 0)
        #expect(abs(synth.beat - 4 * BeatClock.bpm / 60) < 0.1)
    }

    @Test func effectsStillPlayWhileTheMusicIsMuted() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        synth.play(SfxEvent(kind: .pop, a: 0, b: 0))
        let audio = synth.renderOffline(frames: Int(Self.rate), musicOn: false)
        #expect(peak(of: audio) > 0.01)
    }

    @Test func movingMakesTheMusicLouder() {
        func loudness(_ energy: Float) -> Float {
            let synth = GrooveSynth(sampleRate: Self.rate)
            var total: Float = 0
            for _ in 0..<1_000 {
                total += synth.renderOffline(frames: 480, targetEnergy: energy).left.reduce(0) { $0 + abs($1) }
            }
            return total
        }
        #expect(loudness(1) > loudness(0))
    }

    @Test func endedVoicesAreFreed() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        synth.play(SfxEvent(kind: .fanfare, a: 0, b: 0))
        _ = synth.renderOffline(frames: 4_800, musicOn: false)
        #expect(synth.activeVoices > 0)
        _ = synth.renderOffline(frames: Int(Self.rate * 8), musicOn: false)
        #expect(synth.activeVoices == 0)
    }

    @Test func tooManyEffectsAtOnceStayBounded() {
        let synth = GrooveSynth(sampleRate: Self.rate)
        for _ in 0..<200 { synth.play(SfxEvent(kind: .splat, a: 1, b: 0)) }
        let p = peak(of: synth.renderOffline(frames: Int(Self.rate)))
        #expect(p < 1.0)
    }
}
