//
//  PersonLock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 19/11/26.
//

import simd

// Picks the one child in front of the iPad and keeps following that child, so people walking behind are ignored.
nonisolated struct PersonLock: Sendable {
    static let maxJump: Float = 0.15
    static let widthRatio: ClosedRange<Float> = 0.45...1.8
    static let grace: Double = 0.5

    private(set) var anchor: SIMD2<Float>?
    private var width: Float = 0
    private var lastSeen: Double = 0

    var isLocked: Bool { anchor != nil }

    // Returns the followed child's body in this picture, or nil when the child is not seen or nobody is locked yet.
    mutating func update(bodies: [BodyFrame], at time: Double) -> BodyFrame? {
        if let anchor {
            if let body = follow(bodies, from: anchor) {
                keep(body, at: time)
                return body
            }
            if time - lastSeen <= Self.grace { return nil }
            self.anchor = nil
        }
        guard let body = Self.onlyChildInPlace(bodies) else { return nil }
        keep(body, at: time)
        return body
    }

    mutating func reset() { anchor = nil }

    // The middle of the body, from the neck, shoulders and hips it can see.
    static func center(of body: BodyFrame) -> SIMD2<Float>? {
        let points = [body[.neck], body[.leftShoulder], body[.rightShoulder], body[.leftHip], body[.rightHip]]
            .compactMap { $0?.location }
        guard !points.isEmpty else { return nil }
        return points.reduce(.zero, +) / Float(points.count)
    }

    // The single body standing at painting distance in the middle; nil when nobody or more than one person is there.
    static func onlyChildInPlace(_ bodies: [BodyFrame]) -> BodyFrame? {
        let inPlace = bodies.filter { body in
            guard let shoulders = body.shoulders else { return false }
            return shoulders.width >= DistanceGate.farWidth
                && abs(shoulders.centerX - 0.5) <= DistanceGate.centerTolerance
        }
        return inPlace.count == 1 ? inPlace[0] : nil
    }

    private func follow(_ bodies: [BodyFrame], from anchor: SIMD2<Float>) -> BodyFrame? {
        var best: (body: BodyFrame, distance: Float)?
        for body in bodies {
            guard let center = Self.center(of: body) else { continue }
            let distance = simd_distance(center, anchor)
            guard distance < Self.maxJump else { continue }
            if let shoulders = body.shoulders, width > 0,
               !Self.widthRatio.contains(shoulders.width / width) { continue }
            if best == nil || distance < best!.distance { best = (body, distance) }
        }
        return best?.body
    }

    private mutating func keep(_ body: BodyFrame, at time: Double) {
        anchor = Self.center(of: body)
        if let shoulders = body.shoulders { width = shoulders.width }
        lastSeen = time
    }
}
