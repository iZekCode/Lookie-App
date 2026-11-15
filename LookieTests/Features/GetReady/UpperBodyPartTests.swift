//
//  UpperBodyPartTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
import simd
@testable import Lookie

struct UpperBodyPartTests {
    private func frame(_ joints: [BodyJoint: SIMD2<Float>]) -> BodyFrame {
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        for (joint, p) in joints { points[joint.rawValue] = BodyPoint(location: p, confidence: 0.9) }
        return BodyFrame(points: points, imageAspect: 1.5)
    }

    private let whole: [BodyJoint: SIMD2<Float>] = [
        .nose: SIMD2(0.5, 0.35), .neck: SIMD2(0.5, 0.5),
        .leftShoulder: SIMD2(0.58, 0.55), .rightShoulder: SIMD2(0.42, 0.55),
        .leftElbow: SIMD2(0.68, 0.55), .rightElbow: SIMD2(0.32, 0.55),
        .leftWrist: SIMD2(0.7, 0.35), .rightWrist: SIMD2(0.3, 0.35)
    ]

    @Test func everythingSeenWithBothPalms() {
        let parts = UpperBodyPart.seen(in: frame(whole), palms: [SIMD2(0.3, 0.3), SIMD2(0.7, 0.3)], aspect: 1.5)
        #expect(parts == Set(UpperBodyPart.allCases))
    }

    @Test func sidesFollowTheScreenNotTheJointName() {
        var joints = whole
        joints[.leftWrist] = nil
        let parts = UpperBodyPart.seen(in: frame(joints), palms: [], aspect: 1.5)
        #expect(parts.contains(.leftForearm))
        #expect(!parts.contains(.rightForearm))
        #expect(parts.contains(.rightUpperArm))
    }

    @Test func aHandNeedsAPalmNearItsWrist() {
        let parts = UpperBodyPart.seen(in: frame(whole), palms: [SIMD2(0.3, 0.32), SIMD2(0.5, 0.9)], aspect: 1.5)
        #expect(parts.contains(.leftHand))
        #expect(!parts.contains(.rightHand))
    }

    @Test func noHeadNoTorsoWhenMissing() {
        var joints = whole
        joints[.nose] = nil
        joints[.leftShoulder] = nil
        let parts = UpperBodyPart.seen(in: frame(joints), palms: [], aspect: 1.5)
        #expect(!parts.contains(.head))
        #expect(!parts.contains(.torso))
        #expect(!parts.contains(.rightUpperArm))
        #expect(parts.contains(.rightForearm))
    }
}
