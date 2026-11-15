//
//  BrushScrub.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation

// One hand's brush sound: it plays tiny overlapping pieces of the recording, and how far through the recording it moves follows how far the hand moves, so a fast stroke is louder, higher and brighter and a still hand is silent.
nonisolated struct BrushScrub: Sendable {
    static let grainLength = 4096
    static let grainCount = 3

    private struct Grain: Sendable {
        var position = 0.0
        var rate = 1.0
        var age = 0
        var isActive = false
    }

    private var grains = [Grain](repeating: Grain(), count: BrushScrub.grainCount)
    private let window: [Float]
    private var cursor = 0.0
    private var untilNextGrain = 0
    private var gain: Float = 0
    private var filter: Float = 0
    private var seed: UInt32

    init(seed: UInt32 = 1) {
        self.seed = seed == 0 ? 1 : seed
        window = (0..<Self.grainLength).map { 0.5 - 0.5 * cos(2 * Float.pi * Float($0) / Float(Self.grainLength)) }
    }

    // Fills `count` samples at the playback rate `outputRate`; the recording's own rate may differ and is allowed for.
    mutating func render(into out: UnsafeMutablePointer<Float>, count: Int, params: BrushScrubParams,
                         source: BrushSamples, outputRate: Float) {
        let n = source.samples.count
        guard n > Self.grainLength * 2, outputRate > 0 else {
            for i in 0..<count { out[i] = 0 }
            return
        }
        if params.level <= 0, gain < 0.0005 {
            gain = 0
            filter = 0
            for i in 0..<count { out[i] = 0 }
            return
        }
        if params.accent, !source.onsets.isEmpty {
            cursor = Double(source.onsets[Int(nextRandom() % UInt32(source.onsets.count))])
            untilNextGrain = 0
        }
        let rateScale = Double(source.sampleRate / outputRate)
        let scrub = Double(params.scrub) * rateScale
        let pitch = Double(params.pitch) * rateScale
        let attack = 1 - exp(-1 / (0.012 * outputRate))
        let release = 1 - exp(-1 / (0.09 * outputRate))
        let cutoff = 900 + 9000 * params.brightness * params.brightness
        let smoothing = 1 - exp(-2 * Float.pi * cutoff / outputRate)
        let hop = Self.grainLength / 2
        let total = Double(n)

        source.samples.withUnsafeBufferPointer { src in
            for i in 0..<count {
                if untilNextGrain <= 0 {
                    spawnGrain(pitch: pitch, total: total, hop: hop)
                    untilNextGrain = hop
                }
                untilNextGrain -= 1
                cursor += scrub
                if cursor >= total { cursor -= total }

                var sum: Float = 0
                for g in 0..<grains.count where grains[g].isActive {
                    let low = Int(grains[g].position)
                    let fraction = Float(grains[g].position - Double(low))
                    let next = low + 1 < n ? low + 1 : 0
                    sum += window[grains[g].age] * (src[low] * (1 - fraction) + src[next] * fraction)
                    grains[g].position += grains[g].rate
                    if grains[g].position >= total { grains[g].position -= total }
                    grains[g].age += 1
                    if grains[g].age >= Self.grainLength { grains[g].isActive = false }
                }
                gain += (params.level - gain) * (params.level > gain ? attack : release)
                filter += smoothing * (sum * gain - filter)
                out[i] = tanhf(filter)
            }
        }
    }

    private mutating func spawnGrain(pitch: Double, total: Double, hop: Int) {
        guard let slot = grains.firstIndex(where: { !$0.isActive }) else { return }
        let jitter = (Double(nextRandom() % 1000) / 1000 - 0.5) * Double(hop) * 0.5
        var start = cursor + jitter
        if start < 0 { start += total }
        if start >= total { start -= total }
        let wobble = 1 + (Double(nextRandom() % 1000) / 1000 - 0.5) * 0.06
        grains[slot] = Grain(position: start, rate: pitch * wobble, age: 0, isActive: true)
    }

    private mutating func nextRandom() -> UInt32 {
        seed ^= seed << 13
        seed ^= seed >> 17
        seed ^= seed << 5
        return seed
    }
}
