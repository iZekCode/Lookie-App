//
//  PointerTrackerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Testing
import simd
@testable import Lookie

struct PointerTrackerTests {
    @Test func nothingTouchingGivesNoHand() {
        var tracker = PointerTracker()
        #expect(tracker.hands(now: 0).isEmpty)
        #expect(!tracker.isTouching)
    }

    @Test func aTouchIsAnAlwaysClosedPointerHand() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.4, 0.6))
        let hand = try #require(tracker.hands(now: 1).first)
        #expect(hand.pose == .fist && hand.isPointer && hand.tracking && hand.slot == 0)
        #expect(hand.position == SIMD2(0.4, 0.6))
    }

    @Test func theFirstFrameOfATouchHasNoVelocity() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.4, 0.6))
        let hand = try #require(tracker.hands(now: 1).first)
        #expect(hand.velocity == .zero)
    }

    @Test func velocityIsDistanceOverTheFrameTime() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        _ = tracker.hands(now: 1)
        tracker.touch(id: 1, at: SIMD2(0.3, 0.5))
        let hand = try #require(tracker.hands(now: 1.1).first)
        #expect(abs(hand.velocity.x - 1) < 1e-4 && abs(hand.velocity.y) < 1e-4)
    }

    @Test func aStillFingerHasNoVelocity() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        _ = tracker.hands(now: 1)
        let hand = try #require(tracker.hands(now: 1.02).first)
        #expect(hand.velocity == .zero)
    }

    @Test func liftingEndsTheHandAndTheNextTouchStartsFresh() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.1, 0.1))
        _ = tracker.hands(now: 1)
        tracker.lift(id: 1)
        #expect(tracker.hands(now: 1.1).isEmpty)
        tracker.touch(id: 2, at: SIMD2(0.9, 0.9))
        let hand = try #require(tracker.hands(now: 2).first)
        #expect(hand.velocity == .zero, "a new touch must not streak from where the last one ended")
    }

    @Test func positionsOutsideTheViewAreHeldAtTheEdge() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(-0.2, 1.4))
        let hand = try #require(tracker.hands(now: 1).first)
        #expect(hand.position == SIMD2(0, 1))
    }

    @Test func twoFingersAreTwoHandsInTheTwoSlots() {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        tracker.touch(id: 2, at: SIMD2(0.8, 0.5))
        let hands = tracker.hands(now: 1)
        #expect(hands.map(\.slot) == [0, 1])
        #expect(hands[0].position == SIMD2(0.2, 0.5) && hands[1].position == SIMD2(0.8, 0.5))
        #expect(hands.allSatisfy { $0.isPointer })
    }

    @Test func eachFingerKeepsItsOwnVelocity() throws {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        tracker.touch(id: 2, at: SIMD2(0.8, 0.5))
        _ = tracker.hands(now: 1)
        tracker.touch(id: 2, at: SIMD2(0.7, 0.5))
        let hands = tracker.hands(now: 1.1)
        #expect(hands[0].velocity == .zero)
        #expect(abs(hands[1].velocity.x + 1) < 1e-4)
    }

    @Test func aThirdFingerIsIgnored() {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.1, 0.5))
        tracker.touch(id: 2, at: SIMD2(0.5, 0.5))
        tracker.touch(id: 3, at: SIMD2(0.9, 0.5))
        #expect(tracker.hands(now: 1).count == 2)
    }

    @Test func liftingOneFingerLeavesTheOtherPaintingInItsSlot() {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        tracker.touch(id: 2, at: SIMD2(0.8, 0.5))
        tracker.lift(id: 1)
        #expect(tracker.hands(now: 1).map(\.slot) == [1])
        tracker.touch(id: 3, at: SIMD2(0.3, 0.5))
        #expect(tracker.hands(now: 1.1).map(\.slot) == [0, 1], "the freed slot goes to the next finger")
    }

    @Test func liftAllEndsEveryHand() {
        var tracker = PointerTracker()
        tracker.touch(id: 1, at: SIMD2(0.2, 0.5))
        tracker.touch(id: 2, at: SIMD2(0.8, 0.5))
        tracker.liftAll()
        #expect(!tracker.isTouching && tracker.hands(now: 1).isEmpty)
    }
}
