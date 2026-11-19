//
//  MaskHandPicker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import simd

// Keeps at most two hands: a hand that just showed up counts only when it lies on the child in the people mask, and a hand already kept stays kept while it moves on.
nonisolated struct MaskHandPicker: Sendable {
    static let followReach: Float = 0.12
    static let followTime: Double = 0.25
    static let maskRadius = 2

    private var kept: [SIMD2<Float>] = []
    private var keptAt: Double = -.infinity

    // `child` is the child's label in `mask`; without both, it falls back to the two biggest hands.
    mutating func pick(_ hands: [HandObservation], mask: PeopleMask?, child: UInt8?, aspect: Float,
                       at time: Double) -> [HandObservation] {
        let scale = SIMD2<Float>(aspect, 1)
        let recent = time - keptAt <= Self.followTime ? kept : []
        var following: [(HandObservation, Float)] = []
        var owned: [(HandObservation, Float)] = []
        for hand in hands {
            guard let wrist = hand[.wrist], let size = HandPicker.size(of: hand, scale: scale) else { continue }
            if recent.contains(where: { simd_distance($0 * scale, wrist * scale) < Self.followReach }) {
                following.append((hand, size))
            } else if let mask, let child, Self.lies(hand, on: child, in: mask) {
                owned.append((hand, size))
            }
        }

        let picked: [HandObservation]
        if mask == nil || child == nil, following.isEmpty {
            picked = HandPicker.pick(hands, body: nil, aspect: aspect)
        } else {
            picked = (following.sorted { $0.1 > $1.1 } + owned.sorted { $0.1 > $1.1 }).prefix(2).map(\.0)
        }
        let wrists = picked.compactMap { $0[.wrist] }
        if !wrists.isEmpty {
            kept = wrists
            keptAt = time
        }
        return picked
    }

    mutating func reset() {
        kept = []
        keptAt = -.infinity
    }

    private static func lies(_ hand: HandObservation, on child: UInt8, in mask: PeopleMask) -> Bool {
        [hand[.wrist], hand[.middleMCP], hand[.indexMCP]].compactMap { $0 }
            .contains { mask.covers(child, near: $0, radius: maskRadius) }
    }
}
