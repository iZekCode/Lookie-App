//
//  GalleryHandsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics
import Testing
import simd
@testable import Lookie

struct GalleryHandsTests {
    private let dt = 0.1
    private let next = HoverTarget(id: "next", frame: CGRect(x: 0.6, y: 0.85, width: 0.1, height: 0.1))
    private let frameA = HoverTarget(id: "frame-0", frame: CGRect(x: 0.1, y: 0.1, width: 0.3, height: 0.3))
    private let frameB = HoverTarget(id: "frame-1", frame: CGRect(x: 0.5, y: 0.1, width: 0.3, height: 0.3))

    private func hand(_ pose: HandPose, _ x: Float, _ y: Float, slot: Int = 1, tracking: Bool = true) -> HandState {
        HandState(slot: slot, pose: pose, position: SIMD2(x, y), velocity: .zero, tracking: tracking)
    }

    private func hold(_ hands: inout GalleryHands, _ states: [HandState], seconds: Double, frames: [HoverTarget]? = nil,
                      start: Double = 0) -> [GalleryHands.Event] {
        var events: [GalleryHands.Event] = []
        for k in 0..<Int((seconds / dt).rounded()) {
            events += hands.update(states, dt: dt, now: start + Double(k) * dt, buttons: [next], frames: frames ?? [frameA, frameB])
        }
        return events
    }

    @Test func openHandSwipedLeftSlidesToTheNextSlide() {
        var hands = GalleryHands()
        var events: [GalleryHands.Event] = []
        for k in 0...12 {
            let x = 0.8 - 0.4 * Float(k) / 12
            events += hands.update([hand(.open, x, 0.6)], dt: 1.0 / 30, now: Double(k) / 30, buttons: [], frames: [])
        }
        #expect(events == [.swipe(.next)])
    }

    @Test func openHandRestingOnAnArrowPressesItOnce() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.open, 0.65, 0.9)], seconds: 3) == [.press("next")])
    }

    @Test func fistOnAnArrowDoesNotPressIt() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.fist, 0.65, 0.9)], seconds: 2).isEmpty)
        #expect(hands.dwell == nil)
    }

    @Test func fistHeldOverAFrameOpensThatFrame() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.fist, 0.65, 0.25)], seconds: 2) == [.press("frame-1")])
    }

    @Test func fistRingFillsOverTheFrameItIsOn() throws {
        var hands = GalleryHands()
        _ = hold(&hands, [hand(.fist, 0.2, 0.25)], seconds: 0.5)
        let ring = try #require(hands.fistHold)
        #expect(ring.id == "frame-0")
        #expect(ring.progress > 0.4)
    }

    @Test func movingTheFistToAnotherFrameStartsTheHoldAgain() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.fist, 0.2, 0.25)], seconds: 0.7).isEmpty)
        #expect(hold(&hands, [hand(.fist, 0.65, 0.25)], seconds: 0.7, start: 10).isEmpty)
    }

    @Test func openHandOverAFrameDoesNotOpenIt() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.open, 0.2, 0.25)], seconds: 2).isEmpty)
    }

    @Test func noFramesMeansNothingToOpenWhileTheWallSlides() {
        var hands = GalleryHands()
        #expect(hold(&hands, [hand(.fist, 0.2, 0.25)], seconds: 2, frames: []).isEmpty)
        #expect(hands.fistHold == nil)
    }

    @Test func handsThatAreNotTrackedAreIgnored() {
        var hands = GalleryHands()
        let ghosts = [hand(.open, 0.65, 0.9, tracking: false), hand(.fist, 0.2, 0.25, slot: 0, tracking: false)]
        #expect(hold(&hands, ghosts, seconds: 2).isEmpty)
    }

    @Test func resetWaitsForTheHandToLeaveBeforePressing() {
        var hands = GalleryHands()
        hands.reset()
        #expect(hold(&hands, [hand(.open, 0.65, 0.9)], seconds: 2).isEmpty)
        _ = hold(&hands, [], seconds: 0.1, start: 10)
        #expect(hold(&hands, [hand(.open, 0.65, 0.9)], seconds: 1.5, start: 11) == [.press("next")])
    }

    @Test func resetClearsTheRings() {
        var hands = GalleryHands()
        _ = hold(&hands, [hand(.open, 0.65, 0.9), hand(.fist, 0.2, 0.25, slot: 0)], seconds: 0.5)
        hands.reset()
        #expect(hands.dwell == nil)
        #expect(hands.fistHold == nil)
    }
}
