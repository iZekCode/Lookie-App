//
//  CastMotionTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Testing
import simd
@testable import Lookie

struct CastMotionTests {
    @Test func theTravelClipTakesOverWhenItMovesFast() {
        var cast = CastMotion()
        for _ in 0..<60 { cast.update(dt: 1.0 / 60, painting: false, hidden: false, speed: 2, velocityX: 2) }
        #expect(cast.moveBlend > 0.9)
        for _ in 0..<60 { cast.update(dt: 1.0 / 60, painting: false, hidden: false, speed: 0, velocityX: 0) }
        #expect(cast.moveBlend < 0.1)
    }

    @Test func itTurnsTowardsTheWayItGoes() {
        var cast = CastMotion()
        for _ in 0..<60 { cast.update(dt: 1.0 / 60, painting: false, hidden: false, speed: 2, velocityX: -3) }
        #expect(cast.turn < -0.3)
    }

    @Test func paintOozesOnlyAfterItIsHeldStillWhilePainting() {
        var cast = CastMotion()
        #expect(cast.holdDabs(at: .zero, radius: 0.1).isEmpty)
        for _ in 0..<60 { cast.update(dt: 1.0 / 60, painting: true, hidden: false, speed: 0, velocityX: 0) }
        #expect(cast.holdDabs(at: .zero, radius: 0.1).count == 8)
        cast.update(dt: 1.0 / 60, painting: false, hidden: false, speed: 0, velocityX: 0)
        #expect(cast.holdDabs(at: .zero, radius: 0.1).isEmpty)
    }
}
