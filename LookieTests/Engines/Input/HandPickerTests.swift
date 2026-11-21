//
//  HandPickerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 19/11/26.
//

import Testing
@testable import Lookie

struct HandPickerTests {
    private func hand(at wrist: SIMD2<Float>, size: Float) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = wrist
        joints[HandJoint.middleMCP.rawValue] = wrist - SIMD2(0, size)
        return HandObservation(joints: joints, confidence: 1)
    }

    private func child(leftWrist: SIMD2<Float>?, rightWrist: SIMD2<Float>?) -> BodyFrame {
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        points[BodyJoint.leftShoulder.rawValue] = BodyPoint(location: SIMD2(0.4, 0.4), confidence: 1)
        points[BodyJoint.rightShoulder.rawValue] = BodyPoint(location: SIMD2(0.6, 0.4), confidence: 1)
        if let leftWrist { points[BodyJoint.leftWrist.rawValue] = BodyPoint(location: leftWrist, confidence: 1) }
        if let rightWrist { points[BodyJoint.rightWrist.rawValue] = BodyPoint(location: rightWrist, confidence: 1) }
        return BodyFrame(points: points, imageAspect: 1)
    }

    @Test func keepsTheChildsHandsAndDropsABackgroundHand() {
        let body = child(leftWrist: SIMD2(0.3, 0.5), rightWrist: SIMD2(0.7, 0.5))
        let left = hand(at: SIMD2(0.31, 0.5), size: 0.06)
        let right = hand(at: SIMD2(0.69, 0.5), size: 0.06)
        let stranger = hand(at: SIMD2(0.9, 0.2), size: 0.06)
        let picked = HandPicker.pick([stranger, left, right], body: body, aspect: 1)
        #expect(picked.map { $0[.wrist] } == [left[.wrist], right[.wrist]])
    }

    @Test func dropsATinyHandEvenNextToTheChildsWrist() {
        let body = child(leftWrist: SIMD2(0.3, 0.5), rightWrist: nil)
        let tiny = hand(at: SIMD2(0.3, 0.5), size: 0.01)
        #expect(HandPicker.pick([tiny], body: body, aspect: 1).isEmpty)
    }

    @Test func eachWristTakesOnlyOneHand() {
        let body = child(leftWrist: SIMD2(0.3, 0.5), rightWrist: nil)
        let near = hand(at: SIMD2(0.3, 0.5), size: 0.06)
        let alsoNear = hand(at: SIMD2(0.33, 0.5), size: 0.06)
        let picked = HandPicker.pick([alsoNear, near], body: body, aspect: 1)
        #expect(picked.map { $0[.wrist] } == [near[.wrist]])
    }

    @Test func usesTheElbowWhenTheWristIsNotSeen() {
        var body = child(leftWrist: nil, rightWrist: nil)
        body.points[BodyJoint.rightElbow.rawValue] = BodyPoint(location: SIMD2(0.7, 0.45), confidence: 1)
        let right = hand(at: SIMD2(0.8, 0.45), size: 0.06)
        #expect(HandPicker.pick([right], body: body, aspect: 1).count == 1)
    }

    @Test func withoutTheChildKeepsTheTwoBiggestHands() {
        let small = hand(at: SIMD2(0.1, 0.5), size: 0.02)
        let big = hand(at: SIMD2(0.3, 0.5), size: 0.08)
        let bigger = hand(at: SIMD2(0.7, 0.5), size: 0.09)
        let medium = hand(at: SIMD2(0.5, 0.5), size: 0.05)
        let picked = HandPicker.pick([small, big, medium, bigger], body: nil, aspect: 1)
        #expect(picked.map { $0[.wrist] } == [bigger[.wrist], big[.wrist]])
    }
}
