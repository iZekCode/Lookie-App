//
//  SheetRipplesTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct SheetRipplesTests {
    @Test func startsCalm() {
        let ripples = SheetRipples()
        #expect(ripples.isEmpty)
        #expect(ripples.lift(at: .zero) == 0)
    }

    @Test func aWaveLiftsTheSheetNearItsRingAndFarAwayNothing() {
        var ripples = SheetRipples()
        ripples.add(at: .zero, strength: 1)
        ripples.advance(dt: 0.2)
        var biggest: Float = 0
        for step in 0..<40 { biggest = max(biggest, abs(ripples.lift(at: SIMD2(Float(step) * 0.05, 0)))) }
        #expect(biggest > 0.01)
        #expect(biggest <= SheetRipples.height)
        #expect(abs(ripples.lift(at: SIMD2(30, 0))) < 1e-6)
    }

    @Test func wavesFadeOutAfterTheirLifetime() {
        var ripples = SheetRipples()
        ripples.add(at: .zero, strength: 1)
        ripples.advance(dt: SheetRipples.lifetime - 0.1)
        #expect(!ripples.isEmpty)
        ripples.advance(dt: 0.2)
        #expect(ripples.isEmpty)
    }

    @Test func tooManyWavesDropTheOldest() {
        var ripples = SheetRipples()
        for _ in 0..<(SheetRipples.maxCount + 5) { ripples.add(at: .zero, strength: 0.5) }
        #expect(ripples.count == SheetRipples.maxCount)
    }

    @Test func strongerWavesLiftMore() {
        var weak = SheetRipples()
        var strong = SheetRipples()
        weak.add(at: .zero, strength: 0.2)
        strong.add(at: .zero, strength: 1)
        weak.advance(dt: 0.2)
        strong.advance(dt: 0.2)
        let point = SIMD2<Float>(0.4, 0)
        #expect(abs(strong.lift(at: point)) > abs(weak.lift(at: point)))
    }
}
