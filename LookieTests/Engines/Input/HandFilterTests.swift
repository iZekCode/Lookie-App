//
//  HandFilterTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import Testing
@testable import Lookie

struct HandFilterTests {
    private func hand(at wrist: SIMD2<Float>, size: Float = 0.06) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = wrist
        joints[HandJoint.middleMCP.rawValue] = wrist - SIMD2(0, size)
        return HandObservation(joints: joints, confidence: 1)
    }

    @Test func originalKeepsEveryHandAndTheFirstBody() {
        var filter = HandFilter()
        filter.mode = .original
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        points[BodyJoint.nose.rawValue] = BodyPoint(location: SIMD2(0.1, 0.1), confidence: 1)
        let first = BodyFrame(points: points, imageAspect: 1)
        let second = BodyFrame(points: [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count), imageAspect: 1)
        let (frame, body) = filter.filter(hands: [hand(at: SIMD2(0.5, 0.5)), hand(at: SIMD2(0.2, 0.2), size: 0.01)],
                                          bodies: [first, second], mask: nil, aspect: 1, at: 0)
        #expect(frame.hands.count == 2)
        #expect(frame.debug?.mode == .original)
        #expect(frame.debug?.dropped.isEmpty == true)
        #expect(body?[.nose] != nil)
    }

    @Test func personMaskKeepsOnlyHandsOnTheChild() {
        var filter = HandFilter()
        filter.mode = .personMask
        var labels = [UInt8](repeating: 0, count: 100)
        for y in 2...9 { for x in 3...6 { labels[y * 10 + x] = 1 } }
        for y in 0...3 { labels[y * 10 + 9] = 2 }
        let mask = PeopleMask(width: 10, height: 10, labels: labels)
        let (frame, _) = filter.filter(hands: [hand(at: SIMD2(0.5, 0.6)), hand(at: SIMD2(0.95, 0.3))],
                                       bodies: [], mask: (mask, 1), aspect: 1, at: 0)
        #expect(frame.hands.map { $0[.wrist] } == [SIMD2(0.5, 0.6)])
        #expect(frame.debug?.locked == true)
        #expect(frame.debug?.childMask?.labels.contains(1) == true)
    }

    @Test func switchingTheModeForgetsTheLock() {
        var filter = HandFilter()
        filter.mode = .personMask
        var labels = [UInt8](repeating: 0, count: 100)
        for y in 2...9 { for x in 3...6 { labels[y * 10 + x] = 1 } }
        _ = filter.filter(hands: [], bodies: [], mask: (PeopleMask(width: 10, height: 10, labels: labels), 1), aspect: 1, at: 0)
        filter.mode = .bodyLock
        filter.mode = .personMask
        let (frame, _) = filter.filter(hands: [], bodies: [], mask: nil, aspect: 1, at: 0.1)
        #expect(frame.debug?.locked == false)
    }
}
