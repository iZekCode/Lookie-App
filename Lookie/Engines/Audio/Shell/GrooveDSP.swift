//
//  GrooveDSP.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import AVFoundation
import os

// Sits between the app and the sound card: takes effect requests and settings from the main thread and fills the audio buffers on the audio thread.
nonisolated final class GrooveDSP: @unchecked Sendable {
    private static let queueCapacity = 64

    private let synth: GrooveSynth
    private let lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
    private let queue = UnsafeMutablePointer<SfxEvent>.allocate(capacity: GrooveDSP.queueCapacity)
    private var queueCount = 0                     // guarded by `lock`
    // Plain numbers the audio thread reads without waiting: [beat, energy, music on, tune, effects on]
    private let shared = UnsafeMutablePointer<Double>.allocate(capacity: 5)

    init(sampleRate: Float) {
        synth = GrooveSynth(sampleRate: sampleRate)
        lock.initialize(to: os_unfair_lock())
        queue.initialize(repeating: SfxEvent(kind: .blip, a: 0, b: 0), count: Self.queueCapacity)
        shared.initialize(repeating: 0, count: 5)
        shared[2] = 1
        shared[4] = 1
    }

    deinit {
        lock.deallocate()
        queue.deallocate()
        shared.deallocate()
    }

    // MARK: Main-thread API

    func play(_ event: SfxEvent) {
        os_unfair_lock_lock(lock)
        if queueCount < Self.queueCapacity {
            queue[queueCount] = event
            queueCount += 1
        }
        os_unfair_lock_unlock(lock)
    }

    func setEnergy(_ value: Float) { shared[1] = Double(value) }
    // Mutes only the background music. Sound effects keep playing.
    func setMuted(_ muted: Bool) { shared[2] = muted ? 0 : 1 }
    func setTune(_ tune: Tune) { shared[3] = Double(tune.rawValue) }
    // Silences the sound effects. The music has its own switch.
    func setEffectsMuted(_ muted: Bool) { shared[4] = muted ? 0 : 1 }
    // Musical time in beats (quarter notes) since the start.
    var beat: Double { shared[0] }

    func makeRenderBlock() -> AVAudioSourceNodeRenderBlock {
        return { _, _, frameCount, audioBufferList in
            self.render(frameCount: Int(frameCount), bufferList: audioBufferList)
            return noErr
        }
    }

    // MARK: Render

    // Renders `frames` frames of the whole mix (queued effects, the tune and the beat clock) without a sound device: for tests and tools.
    func renderOffline(frames: Int) -> (left: [Float], right: [Float]) {
        let left = UnsafeMutablePointer<Float>.allocate(capacity: frames)
        let right = UnsafeMutablePointer<Float>.allocate(capacity: frames)
        defer {
            left.deallocate()
            right.deallocate()
        }
        let list = AudioBufferList.allocate(maximumBuffers: 2)
        defer { free(list.unsafeMutablePointer) }
        let bytes = UInt32(frames * MemoryLayout<Float>.size)
        list[0] = AudioBuffer(mNumberChannels: 1, mDataByteSize: bytes, mData: left)
        list[1] = AudioBuffer(mNumberChannels: 1, mDataByteSize: bytes, mData: right)
        render(frameCount: frames, bufferList: list.unsafeMutablePointer)
        return (Array(UnsafeBufferPointer(start: left, count: frames)),
                Array(UnsafeBufferPointer(start: right, count: frames)))
    }

    private func render(frameCount: Int, bufferList: UnsafeMutablePointer<AudioBufferList>) {
        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        guard buffers.count >= 2,
              let left = buffers[0].mData?.assumingMemoryBound(to: Float.self),
              let right = buffers[1].mData?.assumingMemoryBound(to: Float.self) else { return }

        if os_unfair_lock_trylock(lock) {
            if shared[4] > 0.5 {
                for i in 0..<queueCount { synth.play(queue[i]) }
            }
            queueCount = 0
            os_unfair_lock_unlock(lock)
        }
        synth.render(frameCount: frameCount, targetEnergy: Float(shared[1]), musicOn: shared[2] > 0.5,
                     tune: shared[3] >= 0.5 ? .silly : .groove, left: left, right: right)
        shared[0] = synth.beat

        if buffers.count > 2 {
            for b in 2..<buffers.count {
                if let data = buffers[b].mData { memset(data, 0, Int(buffers[b].mDataByteSize)) }
            }
        }
    }
}
