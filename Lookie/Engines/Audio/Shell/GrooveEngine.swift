//
//  GrooveEngine.swift
//  Lookie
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
            reverb.wetDryMix = 20
            engine.attach(source)
            engine.attach(reverb)
            engine.connect(source, to: reverb, format: format)
            engine.connect(reverb, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = Self.baseVolume * volume
            self.dsp = dsp
        }
        if !engine.isRunning {
            do { try engine.start() } catch {
                Logger(subsystem: "Lookie", category: "Audio").error("Audio engine failed to start: \(error.localizedDescription)")
            }
        }
    }

    func stop() {
        wantsRunning = false
        if engine.isRunning { engine.pause() }
    }

    func play(_ kind: Sfx, a: Float = 0, pan: Float = 0) {
        dsp?.play(SfxEvent(kind: kind, a: a, b: pan))
    }

    func play(_ event: SfxEvent) {
        dsp?.play(event)
    }

    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        guard dsp != nil else { return }
        engine.mainMixerNode.outputVolume = Self.baseVolume * volume
    }

    func setSoundOn(_ on: Bool) {
        setMuted(!on)
        setEffectsMuted(!on)
    }

    func setMuted(_ muted: Bool) {
        musicMuted = muted
        dsp?.setMuted(muted)
    }

    func setEffectsMuted(_ muted: Bool) {
        effectsMuted = muted
        dsp?.setEffectsMuted(muted)
    }

    func setTune(_ tune: Tune) {
        self.tune = tune
        dsp?.setTune(tune)
    }

    var beat: Double { dsp?.beat ?? 0 }

    func update(energy: Float, now: Double) {
        dsp?.setEnergy(energy)
        if wantsRunning && dsp != nil && !engine.isRunning && now - lastRestart > 1 {
            lastRestart = now
            try? engine.start()
        }
    }
}
