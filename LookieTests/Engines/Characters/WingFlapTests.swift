//
//  WingFlapTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct WingFlapTests {
    private func run(_ flap: inout WingFlap, seconds: Float, painting: Bool, beatPulse: Float = 0) {
        for _ in 0..<Int(seconds * 60) { flap.step(painting: painting, beatPulse: beatPulse, dt: 1.0 / 60) }
    }

    @Test func startsLazyAndWideOpen() {
        let flap = WingFlap()
        #expect(flap.rate == WingFlap.restRate)
        #expect(flap.open == 1)
    }

    @Test func flapsFasterWhilePainting() {
        var flap = WingFlap()
        run(&flap, seconds: 3, painting: true)
        #expect(abs(flap.rate - WingFlap.paintingRate) < 0.5)
    }

    @Test func slowsDownAgainWhenItStopsPainting() {
        var flap = WingFlap()
        run(&flap, seconds: 3, painting: true)
        run(&flap, seconds: 4, painting: false)
        #expect(abs(flap.rate - WingFlap.restRate) < 0.5)
    }

    @Test func wingsSwingBetweenFoldedAndOpen() {
        var flap = WingFlap()
        var low: Float = 1
        var high: Float = 0
        for _ in 0..<300 {
            flap.step(painting: false, beatPulse: 0, dt: 1.0 / 60)
            low = min(low, flap.open)
            high = max(high, flap.open)
        }
        #expect(low < 0.05)
        #expect(high > 0.95)
    }

    @Test func openStaysBetweenZeroAndOne() {
        var flap = WingFlap()
        for _ in 0..<300 {
            flap.step(painting: true, beatPulse: 1, dt: 1.0 / 60)
            #expect(flap.open >= 0 && flap.open <= 1)
        }
    }

    @Test func theBeatGivesAPop() {
        var calm = WingFlap()
        var popped = WingFlap()
        calm.step(painting: false, beatPulse: 0, dt: 1.0 / 60)
        popped.step(painting: false, beatPulse: 1, dt: 1.0 / 60)
        #expect(popped.open >= calm.open)
    }
}
