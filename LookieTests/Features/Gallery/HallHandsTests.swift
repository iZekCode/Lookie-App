//
//  HallHandsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics
import Testing
import simd
@testable import Lookie

struct HallHandsTests {
    private let dt = 0.1
    private let painting = CGRect(x: 0.3, y: 0.2, width: 0.4, height: 0.5)
    private let button = HoverTarget(id: "open", frame: CGRect(x: 0.4, y: 0.8, width: 0.2, height: 0.15))

    private func hand(_ pose: HandPose, _ x: Float, _ y: Float, slot: Int = 1, tracking: Bool = true) -> HandState {
        HandState(slot: slot, pose: pose, position: SIMD2(x, y), velocity: .zero, tracking: tracking)
    }

    // Keeps the hands still for `seconds` and collects every event.
    private func hold(_ hands: inout HallHands, _ states: [HandState], seconds: Double, settled: Bool = true,
                      start: Double = 0) -> [HallHands.Event] {
        var events: [HallHands.Event] = []
        for k in 0..<Int((seconds / dt).rounded()) {
            events += hands.update(states, dt: dt, now: start + Double(k) * dt, targets: [button], paintingFrame: painting,
                                   settled: settled)
        }
        return events
    }

    @Test func openHandSwipedLeftWalksToTheNextPainting() {
        var hands = HallHands()
        var events: [HallHands.Event] = []
        for k in 0...12 {
            let x = 0.8 - 0.4 * Float(k) / 12
            events += hands.update([hand(.open, x, 0.5)], dt: 1.0 / 30, now: Double(k) / 30, targets: [], paintingFrame: painting,
                                   settled: true)
        }
        #expect(events == [.swipe(.next)])
    }

    @Test func openHandRestingOnAButtonPressesItOnce() {
        var hands = HallHands()
        let events = hold(&hands, [hand(.open, 0.5, 0.85)], seconds: 3)
        #expect(events == [.press("open")])
    }

    @Test func ringFillsWhileTheHandRests() throws {
        var hands = HallHands()
        _ = hold(&hands, [hand(.open, 0.5, 0.85)], seconds: 0.5)
        #expect(hands.dwell?.id == "open")
        #expect(try #require(hands.dwell).progress > 0.4)
    }

    @Test func fistOnTheButtonDoesNotPressIt() {
        var hands = HallHands()
        #expect(hold(&hands, [hand(.fist, 0.5, 0.85)], seconds: 2).isEmpty)
        #expect(hands.dwell == nil)
    }

    @Test func fistHeldOverThePaintingOpensIt() {
        var hands = HallHands()
        let events = hold(&hands, [hand(.fist, 0.5, 0.4)], seconds: 2)
        #expect(events == [.press(HallHands.paintingID)])
    }

    @Test func fistRingFillsOverThePainting() throws {
        var hands = HallHands()
        _ = hold(&hands, [hand(.fist, 0.5, 0.4)], seconds: 0.5)
        #expect(try #require(hands.fistProgress) > 0.4)
        _ = hold(&hands, [], seconds: 0.1, start: 10)
        #expect(hands.fistProgress == nil)
    }

    @Test func fistOutsideThePaintingDoesNothing() {
        var hands = HallHands()
        #expect(hold(&hands, [hand(.fist, 0.9, 0.4)], seconds: 2).isEmpty)
        #expect(hands.fistProgress == nil)
    }

    @Test func fistDoesNothingWhileTheCameraStillWalks() {
        var hands = HallHands()
        #expect(hold(&hands, [hand(.fist, 0.5, 0.4)], seconds: 2, settled: false).isEmpty)
    }

    @Test func openHandOverThePaintingDoesNotOpenIt() {
        var hands = HallHands()
        #expect(hold(&hands, [hand(.open, 0.5, 0.4)], seconds: 2).isEmpty)
    }

    @Test func handsThatAreNotTrackedAreIgnored() {
        var hands = HallHands()
        #expect(hold(&hands, [hand(.open, 0.5, 0.85, tracking: false), hand(.fist, 0.5, 0.4, tracking: false)], seconds: 2).isEmpty)
    }

    @Test func resetWaitsForTheHandToLeaveBeforePressing() {
        var hands = HallHands()
        hands.reset()
        #expect(hold(&hands, [hand(.open, 0.5, 0.85)], seconds: 2).isEmpty)
        _ = hold(&hands, [], seconds: 0.1, start: 10)
        #expect(hold(&hands, [hand(.open, 0.5, 0.85)], seconds: 1.5, start: 11) == [.press("open")])
    }

    @Test func resetClearsTheRings() {
        var hands = HallHands()
        _ = hold(&hands, [hand(.open, 0.5, 0.85), hand(.fist, 0.5, 0.4, slot: 0)], seconds: 0.5)
        hands.reset()
        #expect(hands.dwell == nil)
        #expect(hands.fistProgress == nil)
    }
}
