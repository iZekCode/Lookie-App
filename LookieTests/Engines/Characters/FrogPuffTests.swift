//
//  FrogPuffTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct FrogPuffTests {
    @Test func theBeatPuffsTheBelly() {
        let calm = FrogPuff.belly(clock: 0, painting: false, beatPulse: 0)
        let beat = FrogPuff.belly(clock: 0, painting: false, beatPulse: 1)
        #expect(beat.x > calm.x && beat.y > calm.y && beat.z > calm.z)
        #expect(beat.y - calm.y > beat.x - calm.x)
    }

    @Test func theBellyBreathesDeeperWhilePainting() {
        var restingSwing: Float = 0
        var paintingSwing: Float = 0
        for k in 0..<200 {
            let clock = Float(k) * 0.02
            restingSwing = max(restingSwing, abs(FrogPuff.belly(clock: clock, painting: false, beatPulse: 0).x - 1))
            paintingSwing = max(paintingSwing, abs(FrogPuff.belly(clock: clock, painting: true, beatPulse: 0).x - 1))
        }
        #expect(paintingSwing > restingSwing)
    }

    @Test func legsTrailSidewaysTravel() {
        #expect(FrogPuff.legTarget(velocityX: 2) < 0)
        #expect(FrogPuff.legTarget(velocityX: -2) > 0)
        #expect(FrogPuff.legTarget(velocityX: 0) == 0)
    }

    @Test func legsSpreadOppositeWaysAndMoreWhilePainting() {
        let left = FrogPuff.legAngle(lag: 0.2, side: -1, painting: false)
        let right = FrogPuff.legAngle(lag: 0.2, side: 1, painting: false)
        #expect(left == -right)
        #expect(FrogPuff.legAngle(lag: 0.2, side: 1, painting: true) > right)
    }

    @Test func legsSwingTheSameWhicheverWayTheyLag() {
        #expect(FrogPuff.legAngle(lag: 0.3, side: 1, painting: false) == FrogPuff.legAngle(lag: -0.3, side: 1, painting: false))
    }

    @Test func eyeBulbsStayCloseToTheirSize() {
        for k in 0..<100 {
            let scale = FrogPuff.bulbScale(clock: Float(k) * 0.1, index: k % 2, beatPulse: 1)
            #expect(scale > 0.95 && scale < 1.06)
        }
    }
}
