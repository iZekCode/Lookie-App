//
//  PathAccuracyTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import Testing
import simd
@testable import Lookie

struct PathAccuracyTests {
    private let radius: Float = 1.4
    private let center = SIMD2<Float>(3.2, 2)

    private func circle(_ r: Float, at angle: Float) -> SIMD2<Float> {
        center + SIMD2(cos(angle), sin(angle)) * r
    }

    private func accuracy() throws -> PathAccuracy {
        let outline = (0...180).map { circle(radius, at: 2 * .pi * Float($0) / 180) }
        return PathAccuracy(route: try #require(GuideRoute(lines: [outline])))
    }

    private func lap(_ accuracy: inout PathAccuracy, slot: Int = 0, from start: Float = 0, turns: Float = 1,
                     samples: Int? = nil, offset: (Float) -> Float = { _ in 0 }) {
        let count = samples ?? Int(2 * .pi * radius * turns / 0.07)
        for i in 0...count {
            let angle = start + 2 * .pi * turns * Float(i) / Float(count)
            accuracy.record(slot: slot, position: circle(radius + offset(angle), at: angle), painting: true)
        }
        accuracy.record(slot: slot, position: .zero, painting: false)
    }

    private func rows(_ accuracy: inout PathAccuracy) {
        var leftToRight = true
        var y = center.y - radius - 0.3
        while y <= center.y + radius + 0.3 {
            let xs = stride(from: center.x - radius - 0.3, through: center.x + radius + 0.3, by: 0.07).map { $0 }
            for x in leftToRight ? xs : xs.reversed() { accuracy.record(slot: 0, position: SIMD2(x, y), painting: true) }
            accuracy.record(slot: 0, position: .zero, painting: false)
            leftToRight.toggle()
            y += 0.18
        }
    }

    private func scribble(_ accuracy: inout PathAccuracy, gap: Float, lean: Float) {
        let top = center.y - radius - 0.3
        let bottom = center.y + radius + 0.3
        var x = center.x - radius - 0.2
        var from = SIMD2<Float>(x, bottom)
        var up = true
        while x <= center.x + radius + 0.2 {
            x += gap
            let to = SIMD2<Float>(x + (up ? lean : 0), up ? top : bottom)
            let count = Int(simd_distance(from, to) / 0.07)
            for i in 0...count { accuracy.record(slot: 0, position: from + (to - from) * Float(i) / Float(count), painting: true) }
            from = to
            up.toggle()
        }
        accuracy.record(slot: 0, position: .zero, painting: false)
    }

    @Test func nothingIsScoredBeforeAnythingIsPainted() throws {
        let accuracy = try accuracy()
        #expect(accuracy.score == nil)
    }

    @Test func aHandThatIsNotPaintingScoresNothing() throws {
        var accuracy = try accuracy()
        for i in 0...90 { accuracy.record(slot: 0, position: circle(radius, at: Float(i) * 0.07), painting: false) }
        #expect(accuracy.score == nil)
    }

    @Test func oneCleanLineAlongTheOutlineScoresHigh() throws {
        var accuracy = try accuracy()
        lap(&accuracy)
        #expect(try #require(accuracy.score) > 0.9)
    }

    @Test func aLineLaidNextToTheOutlineScoresInTheMiddle() throws {
        var accuracy = try accuracy()
        lap(&accuracy) { _ in 0.6 }
        let score = try #require(accuracy.score)
        #expect(score > 0.3 && score < 0.7)
    }

    @Test func aLineWellAwayFromTheOutlineScoresZero() throws {
        var accuracy = try accuracy()
        lap(&accuracy) { _ in 1.3 }
        #expect(accuracy.score == 0)
    }

    @Test func aMissingQuarterLowersTheScoreByAboutAQuarter() throws {
        var accuracy = try accuracy()
        lap(&accuracy, turns: 0.75)
        let score = try #require(accuracy.score)
        #expect(score > 0.6 && score < 0.85)
    }

    @Test func shortDashesWithGapsScoreLow() throws {
        var accuracy = try accuracy()
        for dash in 0..<10 {
            lap(&accuracy, from: 2 * .pi * Float(dash) / 10, turns: 0.05, samples: 6)
        }
        #expect(try #require(accuracy.score) < 0.5)
    }

    @Test func paintingBackAndForthAcrossTheWholeShapeScoresLow() throws {
        var accuracy = try accuracy()
        rows(&accuracy)
        #expect(try #require(accuracy.score) < 0.6)
    }

    @Test func anOutlineDrawnInTwoLongStrokesStillScoresHigh() throws {
        var accuracy = try accuracy()
        lap(&accuracy, turns: 0.6, samples: Int(2 * .pi * radius * 0.6 / 0.025)) { 0.15 * sin(5 * $0) }
        lap(&accuracy, from: 1.2 * .pi, turns: 0.42, samples: Int(2 * .pi * radius * 0.42 / 0.025)) { 0.2 * sin(3 * $0) }
        #expect(try #require(accuracy.score) > 0.9)
    }

    @Test func goingUpAndDownOverTheShapeScoresLow() throws {
        var accuracy = try accuracy()
        scribble(&accuracy, gap: 0.35, lean: 0.3)
        #expect(try #require(accuracy.score) < 0.4)
    }

    @Test func wigglingAcrossTheOutlineLowersTheScoreOfACleanPass() throws {
        var accuracy = try accuracy()
        lap(&accuracy) { 0.7 * sin(9 * $0) }
        lap(&accuracy)
        #expect(try #require(accuracy.score) < 0.5)
    }

    @Test func paintAwayFromTheOutlineDoesNotChangeTheScore() throws {
        var clean = try accuracy()
        lap(&clean)
        var messy = clean
        for i in 0...60 { messy.record(slot: 1, position: SIMD2(0.3 + Float(i) * 0.01, 0.3 + Float(i % 5) * 0.05), painting: true) }
        #expect(messy.score == clean.score)
    }

    @Test func theBestPassIsTheOneThatCounts() throws {
        var accuracy = try accuracy()
        lap(&accuracy) { _ in 0.6 }
        lap(&accuracy)
        #expect(try #require(accuracy.score) > 0.9)
    }

    @Test func aFastHandStillCountsBecauseItsPositionsAreJoined() throws {
        var accuracy = try accuracy()
        lap(&accuracy, samples: Int(2 * .pi * radius / 0.1))
        #expect(try #require(accuracy.score) > 0.8)
    }

    @Test func aSlowCarefulHandStillScoresHigh() throws {
        var accuracy = try accuracy()
        lap(&accuracy, samples: Int(2 * .pi * radius / 0.01))
        #expect(try #require(accuracy.score) > 0.9)
    }

    @Test func aShakyCameraHandStillScoresHigh() throws {
        var accuracy = try accuracy()
        let count = Int(2 * .pi * radius / 0.02)
        for i in 0...count {
            let angle = 2 * .pi * Float(i) / Float(count)
            let shake = SIMD2(sin(Float(i) * 12.9898), sin(Float(i) * 78.233)) * 0.25
            accuracy.record(slot: 0, position: circle(radius, at: angle) + shake, painting: true)
        }
        #expect(try #require(accuracy.score) > 0.9)
    }

    @Test func aCleanPassOverSharpCornersStillScoresHigh() throws {
        let corners = (0...10).map { k in circle(k % 2 == 0 ? 2 : 0.9, at: .pi / 2 + .pi * Float(k) / 5) }
        var accuracy = PathAccuracy(route: try #require(GuideRoute(lines: [corners])))
        for (from, to) in zip(corners, corners.dropFirst()) {
            let count = Int(simd_distance(from, to) / 0.02)
            for i in 0..<count { accuracy.record(slot: 0, position: from + (to - from) * Float(i) / Float(count), painting: true) }
        }
        #expect(try #require(accuracy.score) > 0.85)
    }

    @Test func aHandThatJumpsFarIsTreatedAsANewStroke() throws {
        var accuracy = try accuracy()
        accuracy.record(slot: 0, position: circle(radius, at: 0), painting: true)
        accuracy.record(slot: 0, position: circle(radius, at: .pi), painting: true)
        #expect(accuracy.score == 0)
    }

    @Test func theVoiceGuideKeepsTheAccuracyOfCameraHandsOnly() throws {
        var guide = try #require(VoiceGuide(lines: [(0...180).map { circle(radius, at: 2 * .pi * Float($0) / 180) }]))
        for i in 0...90 {
            let hand = GuideHandInput(slot: 0, position: circle(radius, at: Float(i) * 0.05), tracking: true, painting: true)
            guide.recordAccuracy(hands: [hand])
        }
        #expect(try #require(guide.accuracy.score) > 0.1)
    }

    @Test func theScoreGoesOnFromAnEarlierPart() throws {
        var whole = try accuracy()
        lap(&whole, turns: 0.5)
        var resumed = try accuracy()
        let restored = resumed.restore(whole.memory)
        #expect(restored)
        #expect(resumed.score == whole.score)
        lap(&whole, from: .pi, turns: 0.5)
        lap(&resumed, from: .pi, turns: 0.5)
        #expect(resumed.score == whole.score)
    }

    @Test func aScoreOfAnotherOutlineIsLeftOut() throws {
        var accuracy = try accuracy()
        var memory = accuracy.memory
        memory.nearest.removeLast()
        let restored = accuracy.restore(memory)
        #expect(!restored)
        #expect(accuracy.score == nil)
    }
}
