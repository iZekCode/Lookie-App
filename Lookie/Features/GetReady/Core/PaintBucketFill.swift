//
//  PaintBucketFill.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import simd

// How full one paint bucket is and which animal's colour it holds: a fist pours its animal's colour, the paint never drains, and the colours do not mix (the bucket takes the colour of the animal that poured last).
nonisolated struct PaintBucketFill: Equatable, Sendable {
    // One animal pouring alone needs this many seconds to fill its bucket.
    static let secondsForOneFist: Float = 3

    private(set) var level: Float = 0
    private(set) var kind: CritterKind?

    var isFull: Bool { level >= 0.9999 }

    // The paint in the bucket as one pigment (zero while the bucket is empty).
    var pigment: SIMD3<Float> {
        kind.map { Paint.pigment($0.colorIndex) } ?? .zero
    }

    // The bucket's paint colour as it shows, laid as oil paint.
    var color: SIMD3<Float> {
        kind == nil ? .zero : Paint.asOil(pigment)
    }

    mutating func pour(_ kind: CritterKind, dt: Float) {
        let amount = min(dt / Self.secondsForOneFist, 1 - level)
        guard amount > 0 else { return }
        level += amount
        self.kind = kind
    }
}
