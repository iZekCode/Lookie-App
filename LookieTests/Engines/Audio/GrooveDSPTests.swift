//
//  GrooveDSPTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct GrooveDSPTests {
    private static let rate: Float = 48_000

    private func peak(_ audio: (left: [Float], right: [Float])) -> Float {
        max(audio.left.map(abs).max() ?? 0, audio.right.map(abs).max() ?? 0)
    }

    @Test func rendersTheTuneThroughTheBufferList() {
        let dsp = GrooveDSP(sampleRate: Self.rate)
        let p = peak(dsp.renderOffline(frames: Int(Self.rate * 4)))
        #expect(p > 0.05 && p < 0.95)
    }

    @Test func beatIsPublishedAfterRendering() {
        let dsp = GrooveDSP(sampleRate: Self.rate)
        #expect(dsp.beat == 0)
        _ = dsp.renderOffline(frames: Int(Self.rate * 4))
        #expect(abs(dsp.beat - 4 * BeatClock.bpm / 60) < 0.1)
    }

    @Test func queuedEffectIsHeardOnTheNextRender() {
        let dsp = GrooveDSP(sampleRate: Self.rate)
        dsp.setMuted(true)
        dsp.play(SfxEvent(kind: .pop, a: 0, b: 0))
        #expect(peak(dsp.renderOffline(frames: Int(Self.rate))) > 0.01)
    }

    @Test func mutingTheMusicLeavesTheEffects() {
        let silent = GrooveDSP(sampleRate: Self.rate)
        silent.setMuted(true)
        #expect(peak(silent.renderOffline(frames: Int(Self.rate))) == 0)
    }

    @Test func mutingTheEffectsDropsThem() {
        let dsp = GrooveDSP(sampleRate: Self.rate)
        dsp.setMuted(true)
        dsp.setEffectsMuted(true)
        dsp.play(SfxEvent(kind: .fanfare, a: 0, b: 0))
        #expect(peak(dsp.renderOffline(frames: Int(Self.rate))) == 0)
        dsp.setEffectsMuted(false)
        dsp.play(SfxEvent(kind: .fanfare, a: 0, b: 0))
        #expect(peak(dsp.renderOffline(frames: Int(Self.rate))) > 0.01)
    }

    @Test func tuneSwitchChangesTheMusic() {
        let groove = GrooveDSP(sampleRate: Self.rate)
        let silly = GrooveDSP(sampleRate: Self.rate)
        silly.setTune(.silly)
        #expect(groove.renderOffline(frames: Int(Self.rate * 2)).left != silly.renderOffline(frames: Int(Self.rate * 2)).left)
    }

    @Test func fullQueueDropsTheExtrasWithoutCrashing() {
        let dsp = GrooveDSP(sampleRate: Self.rate)
        for _ in 0..<500 { dsp.play(SfxEvent(kind: .blip, a: 0.5, b: 0)) }
        let audio = dsp.renderOffline(frames: Int(Self.rate))
        #expect(audio.left.allSatisfy { $0.isFinite })
    }
}
