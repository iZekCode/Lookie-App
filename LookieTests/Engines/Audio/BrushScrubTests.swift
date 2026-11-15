//
//  BrushScrubTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Testing
@testable import Lookie

struct BrushScrubTests {
    private let rate: Float = 48_000

    // A recording that rises from silence to loud, so where the sound is reading from shows in how loud it is.
    private var ramp: BrushSamples {
        let count = 96_000
        return BrushSamples(mono: (0..<count).map { Float($0) / Float(count) * 0.2 * (($0 / 7) % 2 == 0 ? 1 : -1) },
                            sampleRate: rate)
    }

    private func render(_ voice: inout BrushScrub, _ params: BrushScrubParams, count: Int = 48_000) -> [Float] {
        var out = [Float](repeating: 0, count: count)
        out.withUnsafeMutableBufferPointer { buffer in
            voice.render(into: buffer.baseAddress!, count: count, params: params, source: ramp, outputRate: rate)
        }
        return out
    }

    private func loudness(_ samples: [Float]) -> Float {
        (samples.reduce(Float(0)) { $0 + $1 * $1 } / Float(max(samples.count, 1))).squareRoot()
    }

    @Test func aSilentBrushMakesNoSound() {
        var voice = BrushScrub()
        #expect(loudness(render(&voice, BrushScrubParams(level: 0))) == 0)
    }

    @Test func aLoudBrushMakesSoundThatStaysInRange() {
        var voice = BrushScrub()
        let out = render(&voice, BrushScrubParams(level: 1, scrub: 1, pitch: 1, brightness: 0.8))
        #expect(loudness(out) > 0.01)
        #expect(out.allSatisfy { abs($0) <= 1 && $0.isFinite })
    }

    @Test func louderLevelGivesLouderSound() {
        var soft = BrushScrub(seed: 3)
        var strong = BrushScrub(seed: 3)
        let a = loudness(render(&soft, BrushScrubParams(level: 0.2, brightness: 0.8)))
        let b = loudness(render(&strong, BrushScrubParams(level: 1, brightness: 0.8)))
        #expect(b > a * 2)
    }

    @Test func brighterSoundHasMoreHighTones() {
        var dull = BrushScrub(seed: 5)
        var crisp = BrushScrub(seed: 5)
        func roughness(_ s: [Float]) -> Float { zip(s, s.dropFirst()).reduce(0) { $0 + abs($1.1 - $1.0) } / Float(s.count) }
        let a = roughness(render(&dull, BrushScrubParams(level: 1, brightness: 0)))
        let b = roughness(render(&crisp, BrushScrubParams(level: 1, brightness: 1)))
        #expect(b > a)
    }

    @Test func movingFurtherThroughTheRecordingChangesWhatIsHeard() {
        var slow = BrushScrub(seed: 9)
        var fast = BrushScrub(seed: 9)
        let a = loudness(render(&slow, BrushScrubParams(level: 1, scrub: 0.2, brightness: 1)))
        let b = loudness(render(&fast, BrushScrubParams(level: 1, scrub: 2, brightness: 1)))
        #expect(b > a)
    }

    @Test func stoppingFadesOutToSilence() {
        var voice = BrushScrub()
        _ = render(&voice, BrushScrubParams(level: 1, brightness: 0.8))
        let tail = render(&voice, BrushScrubParams(level: 0), count: 48_000)
        #expect(loudness(Array(tail.suffix(4800))) < 0.001)
    }

    @Test func aBiteJumpsToARecordedBiteWithoutBreaking() {
        var voice = BrushScrub(seed: 11)
        _ = render(&voice, BrushScrubParams(level: 1))
        let out = render(&voice, BrushScrubParams(level: 1, accent: true), count: 4096)
        #expect(out.allSatisfy { $0.isFinite })
    }
}
