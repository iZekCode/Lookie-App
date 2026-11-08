//
//  GrooveEngineTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Rona

// These checks never start the engine: real sound output needs a device.
struct GrooveEngineTests {
    @Test func aNewEngineIsNotRunning() {
        let engine = GrooveEngine()
        #expect(!engine.isRunning)
        #expect(engine.beat == 0)
    }

    @Test func settingsAndEffectsBeforeStartAreHarmless() {
        let engine = GrooveEngine()
        engine.setSoundOn(false)
        engine.setMuted(true)
        engine.setEffectsMuted(true)
        engine.setTune(.silly)
        engine.play(.pop, a: 0.5, pan: 0)
        engine.playNote(timbre: 2, pitch: 0.5, pan: 0)
        engine.update(energy: 1, now: 10)
        #expect(!engine.isRunning)
    }

    @Test func stopWithoutStartIsHarmless() {
        let engine = GrooveEngine()
        engine.stop()
        engine.update(energy: 0, now: 5)
        #expect(!engine.isRunning)
    }
}
