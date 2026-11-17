//
//  HandMergeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct HandMergeTests {
    private func camera(slot: Int) -> HandState {
        HandState(slot: slot, pose: .open, position: SIMD2(0.5, 0.5), velocity: .zero, tracking: true)
    }

    private func touch(slot: Int) -> HandState {
        .pointer(at: SIMD2(0.2, 0.3), previous: SIMD2(0.2, 0.3), dt: 1.0 / 60, slot: slot)
    }

    @Test func withoutATouchTheCameraHandsPass() {
        let merged = HandMerge.merge(camera: [camera(slot: 0), camera(slot: 1)], pointers: [])
        #expect(merged.map(\.slot) == [0, 1])
        #expect(merged.allSatisfy { !$0.isPointer })
    }

    @Test func aTouchTakesItsSlotsPlace() {
        let merged = HandMerge.merge(camera: [camera(slot: 0), camera(slot: 1)], pointers: [touch(slot: 0)])
        #expect(merged.count == 2)
        #expect(merged.first { $0.slot == 0 }?.isPointer == true)
        #expect(merged.first { $0.slot == 1 }?.isPointer == false)
    }

    @Test func twoTouchesTakeBothPlaces() {
        let merged = HandMerge.merge(camera: [camera(slot: 0), camera(slot: 1)], pointers: [touch(slot: 0), touch(slot: 1)])
        #expect(merged.count == 2)
        #expect(merged.allSatisfy { $0.isPointer })
    }

    @Test func aTouchOnTheRightLeavesTheLeftCameraHand() {
        let merged = HandMerge.merge(camera: [camera(slot: 0)], pointers: [touch(slot: 1)])
        #expect(merged.count == 2)
        #expect(merged.first { $0.slot == 0 }?.isPointer == false)
    }

    @Test func aTouchAloneIsOneHand() {
        let merged = HandMerge.merge(camera: [], pointers: [touch(slot: 0)])
        #expect(merged.count == 1)
        #expect(merged[0].pose == .fist)
    }
}
