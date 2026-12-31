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
    static let secondsForOneFist: Float = 3

    private(set) var level: Float = 0
    private(set) var kind: CritterKind?

    var isFull: Bool { level >= 0.9999 }

    var pigment: SIMD3<Float> {
        kind?.pigment ?? .zero
    }

    var color: SIMD3<Float> {
        kind == nil ? .zero : Paint.asOil(pigment)
    }

    mutating func pour(_ kind: CritterKind, dt: Float) {
        guard kind.pigment != nil else { return }
        let amount = min(dt / Self.secondsForOneFist, 1 - level)
        guard amount > 0 else { return }
        level += amount
        self.kind = kind
    }
}
