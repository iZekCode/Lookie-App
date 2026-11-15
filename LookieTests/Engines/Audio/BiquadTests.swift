//
//  BiquadTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct BiquadTests {
    private static let rate: Float = 48_000

    private func level(_ filter: Biquad, hz: Float) -> Float {
        var f = filter
        var peak: Float = 0
        for n in 0..<4_800 {
            let y = f.process(sin(2 * Float.pi * hz * Float(n) / Self.rate))
            if n > 2_400 { peak = max(peak, abs(y)) }
        }
        return peak
    }

    @Test func bandPassKeepsItsBandAndCutsTheRest() {
        let filter = Biquad.bandPass(1_000, q: 2, sr: Self.rate)
        #expect(level(filter, hz: 1_000) > 0.8)
        #expect(level(filter, hz: 100) < 0.2)
        #expect(level(filter, hz: 10_000) < 0.2)
    }

    @Test func highPassCutsTheLowRumble() {
        let filter = Biquad.highPass(6_000, q: 0.8, sr: Self.rate)
        #expect(level(filter, hz: 12_000) > 0.7)
        #expect(level(filter, hz: 200) < 0.05)
    }

    @Test func aFilterAboveHearingStaysStable() {
        var filter = Biquad.bandPass(40_000, q: 1, sr: Self.rate)
        for n in 0..<1_000 {
            #expect(filter.process(n % 2 == 0 ? 1 : -1).isFinite)
        }
    }
}
