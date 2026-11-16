//
//  CritterVoice.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

import AVFoundation
import os

// Plays the recorded animal voices, one per hand, and bends them while they play: a faster hand makes the voice faster and higher, a slower one makes it drawl. Each hand is on its own side of the stereo picture.
@MainActor
final class CritterVoice {
    private final class Chain {
        let player = AVAudioPlayerNode()
        let speed = AVAudioUnitVarispeed()
        var fading = false
        var level: Float = 0
    }

    private static let gain: Float = 0.3
    private static let fadeSeconds: Float = 0.2

    private let engine = AVAudioEngine()
    private let chains: [Chain]
    private let buffers: [CritterClip: AVAudioPCMBuffer]
    private var volume: Float = 1
    private var wantsRunning = false
    private var lastRestart: Double = 0

    // Nil when no recording can be read.
    init?(slots: Int) {
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate > 0 ? rate : 48_000, channels: 2) else { return nil }
        var loaded: [CritterClip: AVAudioPCMBuffer] = [:]
        for clip in CritterClip.allCases {
            if let buffer = Self.load(clip.fileName, into: format) { loaded[clip] = buffer }
        }
        guard !loaded.isEmpty else { return nil }
        buffers = loaded
        chains = (0..<slots).map { _ in Chain() }
        for chain in chains {
            engine.attach(chain.player)
            engine.attach(chain.speed)
            engine.connect(chain.player, to: chain.speed, format: format)
            engine.connect(chain.speed, to: engine.mainMixerNode, format: format)
        }
        engine.mainMixerNode.outputVolume = Self.gain * volume
    }

    // The settings board's effects slider, 0 (silent) to 1 (normal).
    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        engine.mainMixerNode.outputVolume = Self.gain * volume
    }

    // Call every frame with this frame's orders (often none); `dt` fades out the voices that are leaving.
    func apply(_ commands: [CritterVoiceCommand], dt: Float) {
        for command in commands where command.slot < chains.count {
            let chain = chains[command.slot]
            switch command.action {
            case .start(let clip):
                guard let buffer = buffers[clip] else { continue }
                begin()
                chain.fading = false
                chain.level = command.volume
                set(chain, command)
                chain.player.scheduleBuffer(buffer, at: nil, options: .interrupts)
                chain.player.play()
            case .steer:
                guard !chain.fading else { continue }
                chain.level = command.volume
                set(chain, command)
            case .fadeOut:
                chain.fading = true
            }
        }
        for chain in chains where chain.fading {
            chain.level -= dt / Self.fadeSeconds
            if chain.level <= 0 {
                chain.fading = false
                chain.level = 0
                chain.player.stop()
            } else {
                chain.player.volume = chain.level
            }
        }
        restartIfStopped()
    }

    // Quiets every voice straight away (leaving the canvas).
    func silence() {
        for chain in chains {
            chain.fading = false
            chain.player.stop()
        }
    }

    // Pauses the engine while the app is in the background; the next voice wakes it again.
    func pause() {
        wantsRunning = false
        silence()
        if engine.isRunning { engine.pause() }
    }

    private func set(_ chain: Chain, _ command: CritterVoiceCommand) {
        chain.speed.rate = min(max(command.rate, 0.5), 2.2)
        chain.player.volume = command.volume
        chain.player.pan = min(max(command.pan, -1), 1)
    }

    private func begin() {
        wantsRunning = true
        guard !engine.isRunning else { return }
        do { try engine.start() } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Animal voices failed to start: \(error.localizedDescription)")
        }
    }

    private func restartIfStopped() {
        let now = CACurrentMediaTime()
        guard wantsRunning, !engine.isRunning, now - lastRestart > 1 else { return }
        lastRestart = now
        try? engine.start()
    }

    // Reads a recording and turns it into the engine's own format (stereo at the speaker's sample rate).
    private static func load(_ name: String, into format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else {
            Logger(subsystem: "Lookie", category: "Audio").error("Missing sound file \(name).mp3")
            return nil
        }
        do {
            let file = try AVAudioFile(forReading: url)
            guard let source = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: source)) != nil,
                  let converter = AVAudioConverter(from: file.processingFormat, to: format) else { return nil }
            let capacity = AVAudioFrameCount(Double(source.frameLength) * format.sampleRate / file.processingFormat.sampleRate) + 1024
            guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
            var supplied = false
            var failure: NSError?
            converter.convert(to: output, error: &failure) { _, status in
                if supplied {
                    status.pointee = .endOfStream
                    return nil
                }
                supplied = true
                status.pointee = .haveData
                return source
            }
            return failure == nil ? output : nil
        } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Cannot read \(name).mp3: \(error.localizedDescription)")
            return nil
        }
    }
}
