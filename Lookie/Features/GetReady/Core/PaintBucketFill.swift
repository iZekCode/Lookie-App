//
//  PaintBucketFill.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import simd

// How full the paint bucket is and which colours went in: each fist pours its animal's colour, and the paint never drains.
nonisolated struct PaintBucketFill: Equatable, Sendable {
    // One animal pouring alone needs this many seconds to fill the bucket.
    static let secondsForOneFist: Float = 8

    private(set) var level: Float = 0
    private(set) var poured: [CritterKind: Float] = [:]

    var isFull: Bool { level >= 0.9999 }

    // The paint in the bucket as one pigment: the animals' paints stirred together the way paints mix, each weighted by how much
    // it poured (a weighted geometric mean, so each paint takes away light like a real pigment: blue and yellow make green,
    // red and blue make purple, not grey).
    var pigment: SIMD3<Float> {
        let total = poured.values.reduce(0, +)
        guard total > 0 else { return .zero }
        let logs = poured.reduce(SIMD3<Float>.zero) { sum, entry in
            let paint = simd_max(Paint.pigment(entry.key.colorIndex), SIMD3(repeating: 0.02))
            return sum + SIMD3(log(paint.x), log(paint.y), log(paint.z)) * (entry.value / total)
        }
        return SIMD3(exp(logs.x), exp(logs.y), exp(logs.z))
    }

    // The bucket's paint colour as it shows, laid as oil paint.
    var color: SIMD3<Float> {
        poured.isEmpty ? .zero : Paint.asOil(pigment)
    }

    mutating func pour(_ kind: CritterKind, dt: Float) {
        let amount = min(dt / Self.secondsForOneFist, 1 - level)
        guard amount > 0 else { return }
        level += amount
        poured[kind, default: 0] += amount
    }
}
