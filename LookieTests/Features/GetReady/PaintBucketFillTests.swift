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

    @Test func oneFistFillsInEightSeconds() {
        var fill = PaintBucketFill()
        for _ in 0..<480 { fill.pour(.ladybug, dt: 1.0 / 60) }
        #expect(abs(fill.level - 1) < 0.001)
        #expect(fill.isFull)
    }

    @Test func twoFistsFillInFour() {
        var fill = PaintBucketFill()
        for _ in 0..<240 {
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
        #expect(fill.poured[.bee] == 1)
    }

    @Test func colourIsThePourWeightedAverage() {
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 3)
        fill.pour(.butterfly, dt: 1)
        let expected = Paint.asOil(Paint.pigment(CritterKind.ladybug.colorIndex) * 0.75
                                   + Paint.pigment(CritterKind.butterfly.colorIndex) * 0.25)
        #expect(simd_length(fill.color - expected) < 0.0001)
    }

    @Test func emptyBucketHasNoColour() {
        #expect(PaintBucketFill().color == .zero)
    }
}
