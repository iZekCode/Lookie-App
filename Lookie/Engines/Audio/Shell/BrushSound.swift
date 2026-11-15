//
//  BrushSound.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import AVFoundation
import os
import simd

// One step of a brush on the canvas this frame, and which side of the screen it is on (-1 left to 1 right).
struct BrushStep {
    var slot: Int
    var from: SIMD2<Float>
    var to: SIMD2<Float>
    var pan: Float
}

// The brush on the canvas: follows how the hands really move, so the speed and the length of a stroke change how it sounds. Each hand has its own voice, played on its own side.
@MainActor
final class BrushSound {
    nonisolated static let slotCount = 2
    private static let gain: Float = 0.9

    private let engine = AVAudioEngine()
    private let renderer: BrushRenderer
    private var motions = [BrushMotion](repeating: BrushMotion(), count: BrushSound.slotCount)
    private var wantsRunning = false
    private var lastRestart: Double = 0
    private var volume: Float = 1

    // Nil when the recording cannot be read.
    init?(fileName: String, fileExtension: String) {
        guard let source = Self.load(fileName, fileExtension) else { return nil }
        renderer = BrushRenderer(source: source)
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let sampleRate = rate > 0 ? rate : 48_000
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return nil }
        renderer.outputRate = Float(sampleRate)
        let node = AVAudioSourceNode(format: format, renderBlock: renderer.makeRenderBlock())
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = Self.gain * volume
    }

    // The settings board's effects slider, 0 (silent) to 1 (normal).
    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        engine.mainMixerNode.outputVolume = Self.gain * volume
    }

    // Call every frame with the steps painted this frame; a hand that did not paint lifts its brush.
    func update(steps: [BrushStep], dt: Float) {
        if !steps.isEmpty { start() }
        for slot in 0..<Self.slotCount {
            let step = steps.first { $0.slot == slot }
            let params = motions[slot].update(step: step.map { ($0.from, $0.to) }, dt: dt)
            renderer.set(params, pan: step?.pan, slot: slot)
        }
        restartIfStopped()
    }

    // Quiets every voice straight away (leaving the canvas).
    func silence() {
        motions = [BrushMotion](repeating: BrushMotion(), count: Self.slotCount)
        renderer.silence()
    }

    // Pauses the engine while the app is in the background; the next brush step wakes it again.
    func pause() {
        wantsRunning = false
        silence()
        if engine.isRunning { engine.pause() }
    }

    private func start() {
        wantsRunning = true
        guard !engine.isRunning else { return }
        do { try engine.start() } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Brush sound failed to start: \(error.localizedDescription)")
        }
    }

    private func restartIfStopped() {
        let now = CACurrentMediaTime()
        guard wantsRunning, !engine.isRunning, now - lastRestart > 1 else { return }
        lastRestart = now
        try? engine.start()
    }

    private static func load(_ name: String, _ ext: String) -> BrushSamples? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            Logger(subsystem: "Lookie", category: "Audio").error("Missing sound file \(name).\(ext)")
            return nil
        }
        return decode(url)
    }

    // Reads a recording and mixes it down to one channel.
    nonisolated static func decode(_ url: URL) -> BrushSamples? {
        do {
            let file = try AVAudioFile(forReading: url)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: buffer)) != nil, let channels = buffer.floatChannelData else { return nil }
            let frames = Int(buffer.frameLength)
            let count = Int(buffer.format.channelCount)
            var mono = [Float](repeating: 0, count: frames)
            for c in 0..<count {
                for i in 0..<frames { mono[i] += channels[c][i] / Float(count) }
            }
            return BrushSamples(mono: mono, sampleRate: Float(buffer.format.sampleRate))
        } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Cannot read \(url.lastPathComponent): \(error.localizedDescription)")
            return nil
        }
    }
}

// The part that runs on the audio thread: it mixes the hands' voices; the numbers it follows are handed over under a lock.
private nonisolated final class BrushRenderer: @unchecked Sendable {
    private nonisolated struct Shared {
        var params = [BrushScrubParams](repeating: BrushScrubParams(), count: BrushSound.slotCount)
        var pans = [Float](repeating: 0, count: BrushSound.slotCount)
    }

    private let source: BrushSamples
    private let shared = OSAllocatedUnfairLock(initialState: Shared())
    private var voices = (0..<BrushSound.slotCount).map { BrushScrub(seed: UInt32($0 + 1) &* 2_654_435_761) }
    private var latest = Shared()
    private let scratch = UnsafeMutablePointer<Float>.allocate(capacity: BrushRenderer.chunk)
    private static let chunk = 4096
    var outputRate: Float = 48_000

    init(source: BrushSamples) { self.source = source }

    deinit { scratch.deallocate() }

    // A hand's new numbers; `pan` is nil when the hand did not paint, so it keeps the side it last had.
    func set(_ params: BrushScrubParams, pan: Float?, slot: Int) {
        shared.withLock {
            $0.params[slot].level = params.level
            $0.params[slot].scrub = params.scrub
            $0.params[slot].pitch = params.pitch
            $0.params[slot].brightness = params.brightness
            $0.params[slot].accent = $0.params[slot].accent || params.accent
            if let pan { $0.pans[slot] = pan }
        }
    }

    func silence() {
        shared.withLock {
            for slot in 0..<BrushSound.slotCount {
                $0.params[slot] = BrushScrubParams()
            }
        }
    }

    func makeRenderBlock() -> AVAudioSourceNodeRenderBlock {
        { [self] _, _, frameCount, audioBufferList in
            render(frameCount: Int(frameCount), buffers: UnsafeMutableAudioBufferListPointer(audioBufferList))
            return noErr
        }
    }

    private func render(frameCount: Int, buffers: UnsafeMutableAudioBufferListPointer) {
        if let taken = shared.withLockIfAvailable({ state -> Shared in
            let copy = state
            for slot in 0..<BrushSound.slotCount { state.params[slot].accent = false }
            return copy
        }) {
            latest = taken
        }
        guard buffers.count >= 2,
              let left = buffers[0].mData?.assumingMemoryBound(to: Float.self),
              let right = buffers[1].mData?.assumingMemoryBound(to: Float.self) else { return }
        for i in 0..<frameCount { left[i] = 0; right[i] = 0 }
        var done = 0
        while done < frameCount {
            let count = min(Self.chunk, frameCount - done)
            for slot in 0..<BrushSound.slotCount {
                voices[slot].render(into: scratch, count: count, params: latest.params[slot], source: source, outputRate: outputRate)
                let angle = (latest.pans[slot] + 1) * Float.pi / 4
                let l = cos(angle), r = sin(angle)
                for i in 0..<count {
                    left[done + i] += scratch[i] * l
                    right[done + i] += scratch[i] * r
                }
                latest.params[slot].accent = false
            }
            done += count
        }
    }
}
