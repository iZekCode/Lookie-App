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
                       direction: SIMD2<Float> = SIMD2(1, 0)) -> BrushReading {
        var position = start
        var reading = BrushReading()
        for _ in 0..<frames {
            let next = position + direction * speed * dt
            reading = motion.update(step: (position, next), dt: dt)
            position = next
        }
        return reading
    }

    @Test func aBrushNotPaintingIsSilent() {
        var motion = BrushMotion()
        let reading = motion.update(step: nil, dt: dt)
        #expect(reading.level == 0)
        #expect(!motion.isDown)
    }

    @Test func aStillHandIsSilentAndAMovingOneIsNot() {
        var still = BrushMotion()
        #expect(glide(&still, speed: 0, frames: 30).level == 0)
        var moving = BrushMotion()
        #expect(glide(&moving, speed: 2, frames: 30).level > 0.3)
    }

    @Test func fasterStrokesAreLouder() {
        var slow = BrushMotion()
        var fast = BrushMotion()
        #expect(glide(&fast, speed: 4, frames: 40).level > glide(&slow, speed: 0.5, frames: 40).level)
    }

    @Test func aNewStrokeBeginsOnce() {
        var motion = BrushMotion()
        var begins = 0
        var position = SIMD2<Float>.zero
        for _ in 0..<30 {
            let next = position + SIMD2(2 * dt, 0)
            if motion.update(step: (position, next), dt: dt).began { begins += 1 }
            position = next
        }
        #expect(begins == 1)
    }

    @Test func liftingTheBrushEndsTheStrokeOnceAndTheNextStrokeStartsFresh() {
        var motion = BrushMotion()
        _ = glide(&motion, speed: 2, frames: 30)
        var endings = 0
        var reading = BrushReading()
        for _ in 0..<10 {
            reading = motion.update(step: nil, dt: dt)
            if reading.ended { endings += 1 }
        }
        #expect(endings == 1)
        #expect(reading.level == 0)
        #expect(!motion.isDown)
        #expect(motion.strokeLength > 0)
        _ = motion.update(step: (.zero, SIMD2(0.03, 0)), dt: dt)
        #expect(motion.strokeLength < 0.1)
    }
}
