//
//  PaintBucketFillTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct PaintBucketFillTests {
    @Test func startsEmpty() {
        let fill = PaintBucketFill()
        #expect(fill.level == 0)
        #expect(!fill.isFull)
    }

    @Test func oneFistFillsInThreeSeconds() {
        var fill = PaintBucketFill()
        for _ in 0..<180 { fill.pour(.ladybug, dt: 1.0 / 60) }
        #expect(abs(fill.level - 1) < 0.001)
        #expect(fill.isFull)
    }

    @Test func twoFistsFillInOneAndAHalf() {
        var fill = PaintBucketFill()
        for _ in 0..<90 {
            fill.pour(.ladybug, dt: 1.0 / 60)
            fill.pour(.butterfly, dt: 1.0 / 60)
        }
        #expect(abs(fill.level - 1) < 0.001)
        #expect(fill.isFull)
    }

    @Test func levelStopsAtOne() {
        var fill = PaintBucketFill()
        fill.pour(.bee, dt: 20)
        fill.pour(.bee, dt: 5)
        #expect(fill.level == 1)
        #expect(fill.kind == .bee)
    }

    @Test func theBucketHoldsTheColourOfTheAnimalThatPoured() {
        var fill = PaintBucketFill()
        fill.pour(.butterfly, dt: 1)
        #expect(fill.kind == .butterfly)
        #expect(fill.pigment == CritterKind.butterfly.pigment)
    }

    @Test func coloursDoNotMixTheLastAnimalToPourWins() {
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 0.5)
        fill.pour(.butterfly, dt: 0.5)
        #expect(fill.kind == .butterfly)
        #expect(fill.pigment == CritterKind.butterfly.pigment)
        #expect(abs(fill.level - 1.0 / 3) < 0.001)
    }

    @Test func anAnimalWithoutPaintFillsNothing() {
        var fill = PaintBucketFill()
        fill.pour(.frog, dt: 1)
        #expect(fill == PaintBucketFill())
    }

    @Test func emptyBucketHasNoColour() {
        #expect(PaintBucketFill().color == .zero)
    }
}
