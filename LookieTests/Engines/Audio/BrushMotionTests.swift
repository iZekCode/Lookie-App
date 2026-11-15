//
//  BrushMotionTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Testing
import simd
@testable import Lookie

struct BrushMotionTests {
    private let dt: Float = 1.0 / 60

    private func glide(_ motion: inout BrushMotion, speed: Float, frames: Int, from start: SIMD2<Float> = .zero,
                       direction: SIMD2<Float> = SIMD2(1, 0)) -> BrushScrubParams {
        var position = start
        var params = BrushScrubParams()
        for _ in 0..<frames {
            let next = position + direction * speed * dt
            params = motion.update(step: (position, next), dt: dt)
            position = next
        }
        return params
    }

    @Test func aBrushNotPaintingIsSilent() {
        var motion = BrushMotion()
        let params = motion.update(step: nil, dt: dt)
        #expect(params.level == 0)
        #expect(!motion.isDown)
    }

    @Test func aStillHandIsSilentAndAMovingOneIsNot() {
        var still = BrushMotion()
        #expect(glide(&still, speed: 0, frames: 30).level == 0)
        var moving = BrushMotion()
        #expect(glide(&moving, speed: 2, frames: 30).level > 0.3)
    }

    @Test func fasterStrokesAreLouderHigherBrighterAndScrubFurther() {
        var slow = BrushMotion()
        var fast = BrushMotion()
        let a = glide(&slow, speed: 0.5, frames: 40)
        let b = glide(&fast, speed: 4, frames: 40)
        #expect(b.level > a.level)
        #expect(b.pitch > a.pitch)
        #expect(b.brightness > a.brightness)
        #expect(b.scrub > a.scrub)
    }

    @Test func scrubbingFollowsTheSpeedWithinLimits() {
        var motion = BrushMotion()
        let params = glide(&motion, speed: 2, frames: 60)
        #expect(abs(params.scrub - 1) < 0.1)
        var crawl = BrushMotion()
        #expect(glide(&crawl, speed: 0.1, frames: 60).scrub >= 0.15)
        var rush = BrushMotion()
        #expect(glide(&rush, speed: 30, frames: 60).scrub <= 2.5)
    }

    @Test func aNewStrokeBitesInOnce() {
        var motion = BrushMotion()
        var accents = 0
        var position = SIMD2<Float>.zero
        for _ in 0..<30 {
            let next = position + SIMD2(2 * dt, 0)
            if motion.update(step: (position, next), dt: dt).accent { accents += 1 }
            position = next
        }
        #expect(accents == 1)
    }

    @Test func turningTheHandAroundBitesInAgain() {
        var motion = BrushMotion()
        _ = glide(&motion, speed: 2, frames: 30)
        var accents = 0
        var position = SIMD2<Float>(1, 0)
        for _ in 0..<30 {
            let next = position - SIMD2(2 * dt, 0)
            if motion.update(step: (position, next), dt: dt).accent { accents += 1 }
            position = next
        }
        #expect(accents == 1)
    }

    @Test func aStraightStrokeNeverBitesAgain() {
        var motion = BrushMotion()
        var accents = 0
        var position = SIMD2<Float>.zero
        for _ in 0..<120 {
            let next = position + SIMD2(3 * dt, 0)
            if motion.update(step: (position, next), dt: dt).accent { accents += 1 }
            position = next
        }
        #expect(accents == 1)
    }

    @Test func liftingTheBrushGoesSilentAndTheNextStrokeStartsFresh() {
        var motion = BrushMotion()
        _ = glide(&motion, speed: 2, frames: 30)
        var params = BrushScrubParams()
        for _ in 0..<10 { params = motion.update(step: nil, dt: dt) }
        #expect(params.level == 0)
        #expect(!motion.isDown)
        #expect(motion.strokeLength > 0)
        _ = motion.update(step: (.zero, SIMD2(0.03, 0)), dt: dt)
        #expect(motion.strokeLength < 0.1)
    }

    @Test func aLongStrokeGetsDrierAndBrighter() {
        var short = BrushMotion()
        var long = BrushMotion()
        let a = glide(&short, speed: 2, frames: 10)
        let b = glide(&long, speed: 2, frames: 200)
        #expect(short.dryness < long.dryness)
        #expect(a.brightness < b.brightness)
    }
}
