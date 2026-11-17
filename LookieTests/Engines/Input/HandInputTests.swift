//
//  HandInputTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Testing
import simd
@testable import Lookie

struct HandInputTests {
    // Makes a camera reading with one hand at `palm`, open or as a fist.
    private func frame(palm: SIMD2<Float>, fist: Bool) -> HandFrame {
        HandFrame(hands: [observation(palm: palm, fist: fist)], imageAspect: 0.75)
    }

    private func observation(palm: SIMD2<Float>, fist: Bool) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = palm + SIMD2(0, 0.1)
        for (mcp, pip, tip, dx) in [(HandJoint.indexMCP, HandJoint.indexPIP, HandJoint.indexTip, Float(-0.03)),
                                    (.middleMCP, .middlePIP, .middleTip, 0.0),
                                    (.ringMCP, .ringPIP, .ringTip, 0.03),
                                    (.littleMCP, .littlePIP, .littleTip, 0.06)] {
            joints[mcp.rawValue] = palm + SIMD2(dx, -0.02)
            joints[pip.rawValue] = palm + SIMD2(dx, -0.1)
            joints[tip.rawValue] = palm + SIMD2(dx, fist ? -0.08 : -0.2)
        }
        return HandObservation(joints: joints, confidence: 1)
    }

    @Test func aHandOnTheLeftTakesSlotZero() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: false), now: 0)
        #expect(input.tracked.map(\.slot) == [0])
    }

    @Test func aHandOnTheRightTakesSlotOne() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.7, 0.5), fist: false), now: 0)
        #expect(input.tracked.map(\.slot) == [1])
    }

    @Test func theSameHandKeepsItsIdentityAcrossFrames() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: false), now: 0)
        input.ingest(frame(palm: SIMD2(0.32, 0.5), fist: false), now: 0.03)
        #expect(input.tracked.count == 1)
    }

    @Test func aHandThatLeavesIsForgottenAfterAMoment() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: false), now: 0)
        input.ingest(HandFrame(hands: [], imageAspect: 0.75), now: 0.3)
        #expect(input.tracked.count == 1)
        input.ingest(HandFrame(hands: [], imageAspect: 0.75), now: 0.7)
        #expect(input.tracked.isEmpty)
    }

    @Test func aHandStopsTrackingWhenFramesStop() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: false), now: 0)
        #expect(input.advance(dt: 1.0 / 60, now: 0.1).first?.tracking == true)
        #expect(input.advance(dt: 1.0 / 60, now: 0.4).first?.tracking == false)
    }

    @Test func aClosedHandReadsAsAFist() {
        let input = HandInput()
        for i in 0..<4 { input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: true), now: Double(i) / 30) }
        #expect(input.advance(dt: 1.0 / 60, now: 0.12).first?.pose == .fist)
    }

    @Test func resetForgetsEveryHand() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.3, 0.5), fist: false), now: 0)
        input.reset()
        #expect(input.tracked.isEmpty)
    }

    @Test func palmPositionMapsOntoTheViewReach() {
        let input = HandInput()
        let centre = (HandInput.reachMin + HandInput.reachMax) / 2
        input.ingest(frame(palm: centre, fist: false), now: 0)
        let hand = input.advance(dt: 1.0 / 60, now: 0.0).first
        #expect(hand != nil && abs((hand?.position.x ?? 0) - 0.5) < 0.1)
    }

    // Two hands walk through each other in the middle; each must keep its own slot, whatever order the camera lists them in.
    @Test func twoHandsCrossingKeepTheirOwnSlots() {
        let input = HandInput()
        let step = 1.0 / 30
        for i in 0...24 {
            let t = Float(i) * Float(step)
            let left = observation(palm: SIMD2(0.3 + t, 0.5), fist: false)
            let right = observation(palm: SIMD2(0.7 - t, 0.5), fist: false)
            let hands = i % 2 == 0 ? [left, right] : [right, left]
            input.ingest(HandFrame(hands: hands, imageAspect: 0.75), now: Double(i) * step)
        }
        #expect(input.tracked.count == 2)
        let first = input.tracked.first { $0.slot == 0 }
        let second = input.tracked.first { $0.slot == 1 }
        #expect((first?.palmImage.x ?? 0) > 0.6)
        #expect((second?.palmImage.x ?? 1) < 0.4)
    }

    // One hand drops out of the camera while the other sweeps fast past where it was; the visible hand keeps its own slot.
    @Test func aFastHandNearAMissingOneKeepsItsOwnSlot() {
        let input = HandInput()
        let step = 1.0 / 30
        for i in 0..<6 {
            let both = HandFrame(hands: [observation(palm: SIMD2(0.3, 0.5), fist: false),
                                         observation(palm: SIMD2(0.7, 0.5), fist: false)], imageAspect: 0.75)
            input.ingest(both, now: Double(i) * step)
        }
        let missing = input.tracked.first { $0.slot == 1 }?.palmImage.x ?? 0
        for n in 1...2 {
            input.ingest(frame(palm: SIMD2(0.3 + Float(n) * 0.15, 0.5), fist: false), now: Double(5 + n) * step)
        }
        let first = input.tracked.first { $0.slot == 0 }
        let second = input.tracked.first { $0.slot == 1 }
        #expect((first?.palmImage.x ?? 0) > 0.55)
        #expect(abs((second?.palmImage.x ?? 0) - missing) < 1e-4)
    }

    // The first hand seen sits left of the middle but is really the right one; when the other shows up further left, the slots follow where the hands are.
    @Test func aSecondHandOnTheFarSideTakesTheSlotThatMatchesItsPlace() {
        let input = HandInput()
        input.ingest(frame(palm: SIMD2(0.45, 0.5), fist: false), now: 0)
        #expect(input.tracked.map(\.slot) == [0])
        let both = HandFrame(hands: [observation(palm: SIMD2(0.45, 0.5), fist: false),
                                     observation(palm: SIMD2(0.15, 0.5), fist: false)], imageAspect: 0.75)
        input.ingest(both, now: 0.03)
        let left = input.tracked.first { $0.slot == 0 }
        let right = input.tracked.first { $0.slot == 1 }
        #expect((left?.palmImage.x ?? 1) < 0.3)
        #expect((right?.palmImage.x ?? 0) > 0.4)
    }
}
