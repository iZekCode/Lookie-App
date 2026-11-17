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

    @Test func onePaintStaysItsOwnColour() {
        var fill = PaintBucketFill()
        fill.pour(.butterfly, dt: 2)
        #expect(simd_length(fill.pigment - Paint.pigment(CritterKind.butterfly.colorIndex)) < 0.0001)
    }

    @Test func blueAndYellowMakeGreen() {
        var fill = PaintBucketFill()
        fill.pour(.butterfly, dt: 2)
        fill.pour(.bee, dt: 2)
        let c = fill.color
        #expect(c.y > c.x && c.y > c.z)
    }

    @Test func redAndBlueMakePurple() {
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 2)
        fill.pour(.butterfly, dt: 2)
        let c = fill.color
        #expect(c.x > c.y && c.z > c.y)
    }

    @Test func morePouredPaintPullsTheMixTowardIt() {
        var mostlyRed = PaintBucketFill()
        mostlyRed.pour(.ladybug, dt: 3)
        mostlyRed.pour(.butterfly, dt: 1)
        var mostlyBlue = PaintBucketFill()
        mostlyBlue.pour(.ladybug, dt: 1)
        mostlyBlue.pour(.butterfly, dt: 3)
        #expect(mostlyRed.color.x > mostlyBlue.color.x)
        #expect(mostlyRed.color.z < mostlyBlue.color.z)
    }

    @Test func emptyBucketHasNoColour() {
        #expect(PaintBucketFill().color == .zero)
    }
}
