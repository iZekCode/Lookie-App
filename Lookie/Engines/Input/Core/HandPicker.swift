//
//  HandPicker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 19/11/26.
//

import simd

// Keeps at most two hands, the ones that belong to the child, and drops the hands of people in the background.
nonisolated enum HandPicker {
    static let wristReach: Float = 0.6
    static let elbowReach: Float = 1.2
    static let minSizeToShoulders: Float = 0.15
    static let minSize: Float = 0.04

    // With the child's body, each of its wrists takes the nearest hand; without it, the two biggest hands that are close enough win.
    static func pick(_ hands: [HandObservation], body: BodyFrame?, aspect: Float) -> [HandObservation] {
        let scale = SIMD2<Float>(aspect, 1)
        let sized = hands.compactMap { hand in size(of: hand, scale: scale).map { (hand, $0) } }

        let biggestTwo = sized.filter { $0.1 >= minSize }.sorted { $0.1 > $1.1 }.prefix(2).map(\.0)
        guard let body, let shoulders = body.shoulders else { return biggestTwo }

        let shoulderWidth = shoulders.width * aspect
        let anchors = [(BodyJoint.leftWrist, BodyJoint.leftElbow), (.rightWrist, .rightElbow)]
            .compactMap { wrist, elbow -> (point: SIMD2<Float>, reach: Float)? in
                if let point = body[wrist] { return (point.location * scale, wristReach * shoulderWidth) }
                if let point = body[elbow] { return (point.location * scale, elbowReach * shoulderWidth) }
                return nil
            }
        guard !anchors.isEmpty else { return biggestTwo }
        let candidates = sized.filter { $0.1 >= minSizeToShoulders * shoulderWidth }
        let costs = candidates.map { hand, _ in
            anchors.map { anchor in
                hand[.wrist].map { simd_distance($0 * scale, anchor.point) / anchor.reach } ?? .infinity
            }
        }
        let picks = HandMatcher.assign(costs: costs, limit: 1)
        return zip(candidates, picks).compactMap { candidate, pick in pick == nil ? nil : candidate.0 }
    }

    // How big a hand looks: the distance from the wrist to the middle knuckle.
    static func size(of hand: HandObservation, scale: SIMD2<Float>) -> Float? {
        guard let wrist = hand[.wrist], let knuckle = hand[.middleMCP] ?? hand[.indexMCP] else { return nil }
        return simd_distance(wrist * scale, knuckle * scale)
    }
}
