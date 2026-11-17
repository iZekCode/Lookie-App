//
//  HeldTone.swift
//  Lookie
//
//  Created by Rizki Laeli on 18/11/26.
//

import Foundation

// One long, soft rubbery stretch sound (a round hum with a little rubbing hiss) that glides to whatever pitch and loudness it is told, and fades out by itself when nobody keeps asking for it.
nonisolated struct HeldTone {
    static let pitchGlide: Float = 0.045
    static let swellTime: Float = 0.03
    static let fadeTime: Float = 0.16
    static let giveUpAfter: Float = 0.15
    static let slipTime: Float = 0.03
    static let peak: Float = 0.11

    private var wantedPitch: Float = 440
    private var wantedLevel: Float = 0
    private var wantedBrightness: Float = 0
    private var pitch: Float = 440
    private var level: Float = 0
    private var brightness: Float = 0
    private var phase: Float = 0
    private var slip: Float = 1
    private var hissLow: Float = 0
    private var hissBand: Float = 0
    private var noise = NoiseSource()
    private var quietSamples = 0
    private var left: Float = 0.7
    private var right: Float = 0.7

    var isSounding: Bool { level > 0.0002 || wantedLevel > 0 }

    // Says where the tone should be now; asking again every frame keeps it going.
    mutating func hold(pitch: Float, level: Float, brightness: Float, pan: Float) {
        wantedPitch = min(max(pitch, 40), 8_000)
        wantedLevel = min(max(level, 0), 1)
        wantedBrightness = min(max(brightness, 0), 1)
        if self.level < 0.001 { self.pitch = wantedPitch }
        let angle = (min(max(pan, -1), 1) + 1) * Float.pi / 4
        left = cos(angle)
        right = sin(angle)
        quietSamples = 0
    }

    // Lets the tone fade out now.
    mutating func release() {
        wantedLevel = 0
    }

    // Adds `frameCount` samples of the tone to the two channels.
    mutating func mix(frameCount: Int, sampleRate: Float, left outLeft: UnsafeMutablePointer<Float>, right outRight: UnsafeMutablePointer<Float>) {
        guard isSounding else { return }
        let pitchStep = 1 - exp(-1 / (Self.pitchGlide * sampleRate))
        let swellStep = 1 - exp(-1 / (Self.swellTime * sampleRate))
        let fadeStep = 1 - exp(-1 / (Self.fadeTime * sampleRate))
        let giveUp = Int(Self.giveUpAfter * sampleRate)
        let slipStep = 1 - exp(-1 / (Self.slipTime * sampleRate))
        let wideStep = 1 - exp(-2 * Float.pi * 2_200 / sampleRate)
        let narrowStep = 1 - exp(-2 * Float.pi * 600 / sampleRate)
        let twoPi = 2 * Float.pi
        var slipGoal: Float = 1
        for n in 0..<frameCount {
            quietSamples += 1
            if quietSamples > giveUp { wantedLevel = 0 }
            pitch += (wantedPitch - pitch) * pitchStep
            level += (wantedLevel - level) * (wantedLevel > level ? swellStep : fadeStep)
            brightness += (wantedBrightness - brightness) * pitchStep
            if n % 480 == 0 { slipGoal = 0.8 + 0.2 * (noise.next() + 1) / 2 }
            slip += (slipGoal - slip) * slipStep
            phase += pitch / sampleRate
            if phase >= 1 { phase -= 1 }
            let hum = sin(twoPi * phase) + 0.25 * sin(2 * twoPi * phase) + (0.05 + 0.1 * brightness) * sin(3 * twoPi * phase)
            hissLow += (noise.next() - hissLow) * wideStep
            hissBand += (hissLow - hissBand) * narrowStep
            let rub = (hissLow - hissBand) * brightness * 0.9
            let out = (hum * 0.8 + rub) * level * slip * Self.peak
            outLeft[n] += out * left
            outRight[n] += out * right
        }
        if wantedLevel == 0, level < 0.0002 { level = 0 }
    }
}
