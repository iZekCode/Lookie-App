//
//  VoiceBank.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// A pool of 64 synth voices: starts new sounds, and mixes every sounding voice into a left and a right channel.
nonisolated final class VoiceBank: @unchecked Sendable {
    static let voiceCount = 64
    private static let tableSize = 4096

    let sampleRate: Float
    private let table = UnsafeMutablePointer<Float>.allocate(capacity: VoiceBank.tableSize)
    private let voices = UnsafeMutablePointer<SynthVoice>.allocate(capacity: VoiceBank.voiceCount)
    private var nextVoice = 0
    private var noiseSource = NoiseSource()
    private var held = HeldTone()

    init(sampleRate: Float) {
        self.sampleRate = sampleRate
        for i in 0..<Self.tableSize {
            table[i] = sin(2 * Float.pi * Float(i) / Float(Self.tableSize))
        }
        voices.initialize(repeating: SynthVoice(), count: Self.voiceCount)
    }

    deinit {
        table.deallocate()
        voices.deallocate()
    }

    // How many voices are sounding right now.
    var activeCount: Int {
        var count = 0
        for i in 0..<Self.voiceCount where voices[i].active { count += 1 }
        return count
    }

    // Keeps the one long smooth tone going at this pitch and loudness; ask again every frame to keep it.
    func hold(pitch: Float, level: Float, brightness: Float, pan: Float) {
        held.hold(pitch: pitch, level: level, brightness: brightness, pan: pan)
    }

    // Lets the long tone fade out.
    func releaseHeld() { held.release() }

    // The next hiss value between -1 and 1.
    func noise() -> Float { noiseSource.next() }

    private func sine(_ phase: Float) -> Float {
        let p = phase - phase.rounded(.down)
        let x = p * Float(Self.tableSize)
        let i = Int(x)
        let f = x - Float(i)
        let a = table[i & (Self.tableSize - 1)]
        let b = table[(i + 1) & (Self.tableSize - 1)]
        return a + (b - a) * f
    }

    private static func polyBLEP(_ t: Float, _ dt: Float) -> Float {
        if t < dt {
            let x = t / dt
            return x + x - x * x - 1
        } else if t > 1 - dt {
            let x = (t - 1) / dt
            return x * x + x + x + 1
        }
        return 0
    }

    private func coefficient(seconds: Float) -> Float { exp(-1 / (max(seconds, 0.0005) * sampleRate)) }
    private func lowpass(_ cutoff: Float) -> Float { 1 - exp(-2 * Float.pi * cutoff / sampleRate) }

    // Starts a voice; `decay` is the time to fade by about 60 dB, and `delay` is in samples.
    func start(_ wave: Wave, _ frequency: Float, peak: Float, decay: Float, at delay: Int,
               pan: Float = 0, attack: Float = 0.002, glideFrom: Float? = nil, glideTime: Float = 0,
               vibrato: (depth: Float, rate: Float) = (0, 0), cutoff: Float? = nil,
               filter: Biquad? = nil, fm: (ratio: Float, index: Float, decay: Float)? = nil) {
        var v = SynthVoice()
        v.active = true
        v.delay = max(delay, 0)
        v.wave = wave
        v.glideTarget = frequency
        v.frequency = glideFrom ?? frequency
        v.glideRate = glideFrom == nil ? 0 : 1 - coefficient(seconds: glideTime)
        v.peak = peak
        v.attackStep = peak / max(attack * sampleRate, 1)
        v.decay = exp(-6.9 / (max(decay, 0.01) * sampleRate))
        v.vibratoDepth = vibrato.depth
        v.vibratoRate = vibrato.rate / sampleRate
        v.lowpass = cutoff.map { lowpass($0) } ?? 1
        if let filter {
            v.useFilter = true
            v.filter = filter
        }
        if let fm {
            v.modRatio = fm.ratio
            v.modIndex = fm.index
            v.modDecay = coefficient(seconds: fm.decay)
            v.modPhase = 0.25
        }
        let angle = (max(-1, min(pan, 1)) + 1) * Float.pi / 4
        v.left = cos(angle)
        v.right = sin(angle)
        voices[nextVoice] = v
        nextVoice = (nextVoice + 1) % Self.voiceCount
    }

    // Adds `frameCount` samples of every sounding voice to the two channels (they must be cleared first).
    func mix(frameCount: Int, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>) {
        held.mix(frameCount: frameCount, sampleRate: sampleRate, left: left, right: right)
        let inverseRate = 1 / sampleRate
        for i in 0..<Self.voiceCount where voices[i].active {
            var v = voices[i]
            var first = 0
            if v.delay >= frameCount {
                v.delay -= frameCount
                voices[i] = v
                continue
            } else if v.delay > 0 {
                first = v.delay
                v.delay = 0
            }
            for n in first..<frameCount {
                if v.glideRate > 0 { v.frequency += (v.glideTarget - v.frequency) * v.glideRate }
                var f = v.frequency
                if v.vibratoDepth > 0 {
                    v.vibratoPhase += v.vibratoRate
                    if v.vibratoPhase >= 1 { v.vibratoPhase -= 1 }
                    f *= 1 + v.vibratoDepth * sine(v.vibratoPhase)
                }
                let dt = f * inverseRate
                var s: Float
                switch v.wave {
                case .sine:
                    s = sine(v.phase)
                case .triangle:
                    s = 4 * abs(v.phase - 0.5) - 1
                case .square:
                    var q: Float = v.phase < 0.5 ? 1 : -1
                    q += Self.polyBLEP(v.phase, dt)
                    var shifted = v.phase + 0.5
                    if shifted >= 1 { shifted -= 1 }
                    q -= Self.polyBLEP(shifted, dt)
                    s = q * 0.6
                case .fm:
                    s = sine(v.phase + v.modIndex * 0.159 * sine(v.modPhase))
                    v.modPhase += f * v.modRatio * inverseRate
                    if v.modPhase >= 1 { v.modPhase -= 1 }
                    v.modIndex *= v.modDecay
                case .noise:
                    s = noise()
                }
                v.phase += dt
                if v.phase >= 1 { v.phase -= 1 }
                if v.useFilter { s = v.filter.process(s) }
                if v.lowpass < 1 {
                    v.lowState += (s - v.lowState) * v.lowpass
                    s = v.lowState
                }
                if v.attacking {
                    v.amplitude += v.attackStep
                    if v.amplitude >= v.peak {
                        v.amplitude = v.peak
                        v.attacking = false
                    }
                } else {
                    v.amplitude *= v.decay
                }
                let out = s * v.amplitude
                left[n] += out * v.left
                right[n] += out * v.right
            }
            if !v.attacking && v.amplitude < 0.0003 { v.active = false }
            voices[i] = v
        }
    }
}
