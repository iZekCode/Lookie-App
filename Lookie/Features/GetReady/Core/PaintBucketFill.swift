//
//  PaintBucketFill.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// How full the paint bucket is and which colours went in: each fist pours its animal's colour, and the paint never drains.
nonisolated struct PaintBucketFill: Equatable, Sendable {
    // One animal pouring alone needs this many seconds to fill the bucket.
    static let secondsForOneFist: Float = 8

    private(set) var level: Float = 0
    private(set) var poured: [CritterKind: Float] = [:]

    var isFull: Bool { level >= 0.9999 }

    // The paint colour in the bucket: the paint each animal pours, weighted by how much it poured, shown as oil paint.
    var color: SIMD3<Float> {
        let total = poured.values.reduce(0, +)
        guard total > 0 else { return .zero }
        return Paint.asOil(poured.reduce(SIMD3<Float>.zero) { $0 + Paint.pigment($1.key.colorIndex) * ($1.value / total) })
    }

    mutating func pour(_ kind: CritterKind, dt: Float) {
        let amount = min(dt / Self.secondsForOneFist, 1 - level)
        guard amount > 0 else { return }
        level += amount
        poured[kind, default: 0] += amount
    }
}
