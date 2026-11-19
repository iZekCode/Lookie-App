//
//  MaskHandPickerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import Testing
@testable import Lookie

struct MaskHandPickerTests {
    // Person 1 covers the left half of a 10 by 10 mask, person 2 the right half.
    private let mask = PeopleMask(width: 10, height: 10,
                                  labels: (0..<100).map { $0 % 10 < 5 ? 1 : 2 })

    private func hand(at wrist: SIMD2<Float>, size: Float = 0.06) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = wrist
        joints[HandJoint.middleMCP.rawValue] = wrist - SIMD2(0, size)
        return HandObservation(joints: joints, confidence: 1)
    }

    @Test func keepsOnlyHandsLyingOnTheChild() {
        var picker = MaskHandPicker()
        let mine = hand(at: SIMD2(0.2, 0.5))
        let theirs = hand(at: SIMD2(0.9, 0.5))
        let picked = picker.pick([theirs, mine], mask: mask, child: 1, aspect: 1, at: 0)
        #expect(picked.map { $0[.wrist] } == [mine[.wrist]])
    }

    @Test func aKeptHandStaysKeptWhenItMovesOffTheMask() {
        var picker = MaskHandPicker()
        _ = picker.pick([hand(at: SIMD2(0.45, 0.5))], mask: mask, child: 1, aspect: 1, at: 0)
        let nobodyIsTheChild = PeopleMask(width: 10, height: 10, labels: Array(repeating: 2, count: 100))
        let moved = hand(at: SIMD2(0.52, 0.5))
        let picked = picker.pick([moved], mask: nobodyIsTheChild, child: 1, aspect: 1, at: 0.02)
        #expect(picked.count == 1)
    }

    @Test func keepsAtMostTwoHands() {
        var picker = MaskHandPicker()
        let hands = [hand(at: SIMD2(0.1, 0.3)), hand(at: SIMD2(0.2, 0.5)), hand(at: SIMD2(0.3, 0.8))]
        #expect(picker.pick(hands, mask: mask, child: 1, aspect: 1, at: 0).count == 2)
    }

    @Test func withoutAMaskKeepsTheTwoBiggestHands() {
        var picker = MaskHandPicker()
        let small = hand(at: SIMD2(0.1, 0.5), size: 0.01)
        let big = hand(at: SIMD2(0.9, 0.5))
        let picked = picker.pick([small, big], mask: nil, child: nil, aspect: 1, at: 0)
        #expect(picked.map { $0[.wrist] } == [big[.wrist]])
    }
}
