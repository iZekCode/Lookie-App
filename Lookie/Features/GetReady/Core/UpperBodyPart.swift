//
//  UpperBodyPart.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import simd

// The pieces of the upper-body figure that turn green once the iPad sees them; left and right mean the left and right of the screen.
nonisolated enum UpperBodyPart: CaseIterable, Hashable, Sendable {
    case head, torso
    case leftUpperArm, leftForearm, leftHand
    case rightUpperArm, rightForearm, rightHand

    static let palmReach: Float = 0.2

    // Which pieces the camera sees: a hand counts only when the hand camera finds a palm near that wrist.
    static func seen(in frame: BodyFrame, palms: [SIMD2<Float>], aspect: Float) -> Set<UpperBodyPart> {
        var parts = Set<UpperBodyPart>()
        if frame[.nose] != nil { parts.insert(.head) }
        let leftShoulder = frame[.leftShoulder]?.location
        let rightShoulder = frame[.rightShoulder]?.location
        if leftShoulder != nil, rightShoulder != nil { parts.insert(.torso) }

        let reference = frame[.neck]?.location.x ?? 0.5
        let chains: [(BodyJoint, BodyJoint, BodyJoint, SIMD2<Float>?)] = [
            (.leftShoulder, .leftElbow, .leftWrist, rightShoulder),
            (.rightShoulder, .rightElbow, .rightWrist, leftShoulder)
        ]
        for (shoulderJoint, elbowJoint, wristJoint, other) in chains {
            let shoulder = frame[shoulderJoint]?.location
            let elbow = frame[elbowJoint]?.location
            let wrist = frame[wristJoint]?.location
            guard let anchor = shoulder ?? elbow ?? wrist else { continue }
            let onLeft = anchor.x < (other?.x ?? reference)
            if shoulder != nil, elbow != nil { parts.insert(onLeft ? .leftUpperArm : .rightUpperArm) }
            if elbow != nil, wrist != nil { parts.insert(onLeft ? .leftForearm : .rightForearm) }
            if let wrist, palms.contains(where: { CalibrationHand.distance($0, wrist, aspect: aspect) <= palmReach }) {
                parts.insert(onLeft ? .leftHand : .rightHand)
            }
        }
        return parts
    }
}
