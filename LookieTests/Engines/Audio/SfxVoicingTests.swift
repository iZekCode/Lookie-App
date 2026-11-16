//
//  SfxVoicingTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct SfxVoicingTests {
    private static let rate: Float = 48_000

    // Peak of the difference between a render with `kind` queued and one without, over one second.
    private func effectPeak(_ kind: Sfx, repeats: Int = 1, c: Float = 0) -> (peak: Float, finite: Bool) {
        let plain = GrooveSynth(sampleRate: Self.rate)
        let withEffect = GrooveSynth(sampleRate: Self.rate)
        for _ in 0..<repeats { withEffect.play(SfxEvent(kind: kind, a: 0.5, b: 0, c: c)) }
        let a = plain.renderOffline(frames: Int(Self.rate))
        let b = withEffect.renderOffline(frames: Int(Self.rate))
        var peak: Float = 0
        var finite = true
        for i in 0..<a.left.count {
            for (x, y) in [(a.left[i], b.left[i]), (a.right[i], b.right[i])] {
                if !x.isFinite || !y.isFinite { finite = false }
                peak = max(peak, abs(x - y))
            }
        }
        return (peak, finite)
    }

    @Test func everySoundEffectIsAudible() {
        for kind in Sfx.allCases {
            let result = effectPeak(kind)
            #expect(result.finite, "\(kind) is finite")
            #expect(result.peak > 0.002, "\(kind) is audible")
        }
    }

    @Test func repeatedEffectsStayBounded() {
        for kind in [Sfx.spurt, .flow, .drop, .inkFlow, .gluk] {
            let result = effectPeak(kind, repeats: 20)
            #expect(result.finite, "\(kind) is finite")
            #expect(result.peak < 1.0, "\(kind) stays under full scale")
        }
    }

    @Test func everyBrushAnimalHasAnAudibleVoiceForEveryMoment() {
        for animal in 0..<4 {
            for moment in 1..<3 {
                let plain = GrooveSynth(sampleRate: Self.rate)
                let withVoice = GrooveSynth(sampleRate: Self.rate)
                withVoice.play(SfxEvent(kind: .critter, a: Float(animal), b: 0, c: Float(moment)))
                let a = plain.renderOffline(frames: Int(Self.rate))
                let b = withVoice.renderOffline(frames: Int(Self.rate))
                let peak = zip(a.left, b.left).map { abs($0 - $1) }.max() ?? 0
                #expect(peak > 0.01 && peak < 0.5, "animal \(animal) moment \(moment)")
            }
        }
    }

    @Test func outOfRangeNumbersStayFinite() {
        for kind in Sfx.allCases {
            let synth = GrooveSynth(sampleRate: Self.rate)
            synth.play(SfxEvent(kind: kind, a: 9, b: -9, c: 99))
            synth.play(SfxEvent(kind: kind, a: -9, b: 9, c: -99))
            let audio = synth.renderOffline(frames: Int(Self.rate / 2))
            #expect(audio.left.allSatisfy { $0.isFinite } && audio.right.allSatisfy { $0.isFinite }, "\(kind) is finite")
        }
    }

    @Test func panPlacesTheSoundLeftOrRight() {
        func energy(pan: Float) -> (left: Float, right: Float) {
            let synth = GrooveSynth(sampleRate: Self.rate)
            synth.play(SfxEvent(kind: .pop, a: 0, b: pan))
            let audio = synth.renderOffline(frames: 4_800, musicOn: false)
            return (audio.left.reduce(0) { $0 + abs($1) }, audio.right.reduce(0) { $0 + abs($1) })
        }
        let left = energy(pan: -1)
        let right = energy(pan: 1)
        #expect(left.left > left.right * 5)
        #expect(right.right > right.left * 5)
    }

    @Test func gurgleSoundsTheSameEveryRun() {
        func render() -> [Float] {
            let synth = GrooveSynth(sampleRate: Self.rate)
            synth.play(SfxEvent(kind: .gurgle, a: 0.5, b: 0))
            return synth.renderOffline(frames: 4_800, musicOn: false).left
        }
        #expect(render() == render())
    }
}
