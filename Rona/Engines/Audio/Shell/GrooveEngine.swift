//
//  GrooveEngine.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import AVFoundation
import os

// Owns the audio graph (synth, small room reverb, speakers). Nothing starts until `start()` is called. The synth tune starts muted because the recorded songs play behind the pages; the beat clock still runs.
final class GrooveEngine {
    private let engine = AVAudioEngine()
    private let reverb = AVAudioUnitReverb()
    private var dsp: GrooveDSP?
    private var musicMuted = true
    private var effectsMuted = false
    private var tune = Tune.groove
    private var wantsRunning = false
    private var lastRestart: Double = 0
    private var volume: Float = 1
    private static let baseVolume: Float = 0.85

    var isRunning: Bool { engine.isRunning }

    // Builds the graph the first time, then starts the engine. Safe to call again after `stop()`.
    func start() {
        wantsRunning = true
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
        if dsp == nil {
            let hardwareRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
            let sampleRate = hardwareRate > 0 ? hardwareRate : 48_000
            guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }
            let dsp = GrooveDSP(sampleRate: Float(sampleRate))
            dsp.setMuted(musicMuted)
            dsp.setEffectsMuted(effectsMuted)
            dsp.setTune(tune)
            let source = AVAudioSourceNode(format: format, renderBlock: dsp.makeRenderBlock())
            reverb.loadFactoryPreset(.mediumRoom)
            reverb.wetDryMix = 14
            engine.attach(source)
            engine.attach(reverb)
            engine.connect(source, to: reverb, format: format)
            engine.connect(reverb, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = Self.baseVolume * volume
            self.dsp = dsp
        }
        if !engine.isRunning {
            do { try engine.start() } catch {
                Logger(subsystem: "Rona", category: "Audio").error("Audio engine failed to start: \(error.localizedDescription)")
            }
        }
    }

    // Pauses the engine (leaving the canvas, or the app going to the background); `start()` resumes it.
    func stop() {
        wantsRunning = false
        if engine.isRunning { engine.pause() }
    }

    func play(_ kind: Sfx, a: Float = 0, pan: Float = 0) {
        dsp?.play(SfxEvent(kind: kind, a: a, b: pan))
    }

    // One timelapse note: `pitch` is the place on the pentatonic scale, 0 (low) to 1 (high); `timbre` is 0 to 3.
    func playNote(timbre: Int, pitch: Float, pan: Float) {
        dsp?.play(SfxEvent(kind: .note, a: pitch, b: pan, c: Float(timbre)))
    }

    // The settings board's volume slider, 0 (silent) to 1 (the normal loudness).
    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        engine.mainMixerNode.outputVolume = Self.baseVolume * volume
    }

    // The settings menu's sound switch: turns the music and the sound effects off or on together.
    func setSoundOn(_ on: Bool) {
        setMuted(!on)
        setEffectsMuted(!on)
    }

    // Mutes only the background music; effects and the beat clock carry on.
    func setMuted(_ muted: Bool) {
        musicMuted = muted
        dsp?.setMuted(muted)
    }

    // Silences only the sound effects.
    func setEffectsMuted(_ muted: Bool) {
        effectsMuted = muted
        dsp?.setEffectsMuted(muted)
    }

    // Switches the background tune; sound effects and the beat clock carry on.
    func setTune(_ tune: Tune) {
        self.tune = tune
        dsp?.setTune(tune)
    }

    // Beats since the music started (fractional). Drives the dance-to-the-beat animations.
    var beat: Double { dsp?.beat ?? 0 }

    // Call every frame: passes on how much the child moves, and restarts the engine if the system stopped it.
    func update(energy: Float, now: Double) {
        dsp?.setEnergy(energy)
        if wantsRunning && dsp != nil && !engine.isRunning && now - lastRestart > 1 {
            lastRestart = now
            try? engine.start()
        }
    }
}
