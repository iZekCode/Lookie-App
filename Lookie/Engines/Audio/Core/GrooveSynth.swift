//
//  GrooveSynth.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The whole sound maker without a sound device: the tune, the sound effects and the beat clock, rendered into two channels.
nonisolated final class GrooveSynth: @unchecked Sendable {
    private let bank: VoiceBank
    private let sampleRate: Float
    private var clock: BeatClock
    private var energy: Float = 0
    private var master: Float = 0

    init(sampleRate: Float) {
        self.sampleRate = sampleRate
        bank = VoiceBank(sampleRate: sampleRate)
        clock = BeatClock(sampleRate: sampleRate)
    }

    // Musical time in beats (quarter notes) since the start; it keeps counting while the music is muted.
    var beat: Double { clock.beat }

    // How many voices are sounding right now.
    var activeVoices: Int { bank.activeCount }

    // Starts a sound effect; it is heard from the next render.
    func play(_ event: SfxEvent) {
        SfxVoicing.play(event, into: bank)
    }

    // Renders `frameCount` samples. `targetEnergy` is how much the child moves (0 to 1); `musicOn` only switches the tune, never the effects.
    func render(frameCount: Int, targetEnergy: Float, musicOn: Bool, tune: Tune,
                left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>) {
        let block = Float(frameCount) / sampleRate
        energy += (targetEnergy - energy) * (1 - exp(-block / 1.2))

        // Sequencer: every sixteenth note starts sample-accurately; the clock runs on while the music is off.
        let currentEnergy = energy
        let bank = bank
        clock.advance(frames: frameCount) { offset, step, bar in
            if musicOn {
                GrooveTune.playStep(tune, step: step, bar: bar, energy: currentEnergy, offset: offset, into: bank)
            }
        }

        for n in 0..<frameCount {
            left[n] = 0
            right[n] = 0
        }
        bank.mix(frameCount: frameCount, left: left, right: right)

        // A soft limiter, and a short fade-in so the first block never clicks.
        let masterStep = 1 - exp(-1 / (0.1 * sampleRate))
        for n in 0..<frameCount {
            master += (1 - master) * masterStep
            left[n] = tanh(left[n] * 0.9) * master
            right[n] = tanh(right[n] * 0.9) * master
        }
    }

    // Renders into plain arrays, for tests and tools.
    func renderOffline(frames: Int, targetEnergy: Float = 0, musicOn: Bool = true, tune: Tune = .groove) -> (left: [Float], right: [Float]) {
        var left = [Float](repeating: 0, count: frames)
        var right = [Float](repeating: 0, count: frames)
        left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                guard let lp = l.baseAddress, let rp = r.baseAddress else { return }
                render(frameCount: frames, targetEnergy: targetEnergy, musicOn: musicOn, tune: tune, left: lp, right: rp)
            }
        }
        return (left, right)
    }
}
