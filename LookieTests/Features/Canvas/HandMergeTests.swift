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

    private let touch = HandState.pointer(at: SIMD2(0.2, 0.3), previous: SIMD2(0.2, 0.3), dt: 1.0 / 60)

    @Test func withoutATouchTheCameraHandsPass() {
        let merged = HandMerge.merge(camera: [camera(slot: 0), camera(slot: 1)], pointer: nil)
        #expect(merged.map(\.slot) == [0, 1])
        #expect(merged.allSatisfy { !$0.isPointer })
    }

    @Test func aTouchTakesTheLeftHandsPlace() {
        let merged = HandMerge.merge(camera: [camera(slot: 0), camera(slot: 1)], pointer: touch)
        #expect(merged.count == 2)
        #expect(merged.first { $0.slot == 0 }?.isPointer == true)
        #expect(merged.first { $0.slot == 1 }?.isPointer == false)
    }

    @Test func aTouchAloneIsOneHand() {
        let merged = HandMerge.merge(camera: [], pointer: touch)
        #expect(merged.count == 1)
        #expect(merged[0].pose == .fist)
    }
}
