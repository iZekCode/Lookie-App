//
//  StrokeRecording+Sample.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd
@testable import Rona

// A made-up recording for tests: one line of paint from left to right, a dab every sixtieth of a second.
extension StrokeRecording {
    static func sample(dabs: Int = 90, seconds: Double = 1.5, color: SIMD3<Float> = SIMD3(0.9, 0.2, 0.3),
                       brush: CritterKind = .butterfly) -> StrokeRecording {
        StrokeRecording(events: (0..<dabs).map { k in
            let a = -2 + 4 * Float(k) / Float(dabs)
            let b = -2 + 4 * Float(k + 1) / Float(dabs)
            return .dab(RecordedDab(t: seconds * Double(k) / Double(max(dabs - 1, 1)), from: SIMD2(a, 0.1),
                                    to: SIMD2(b, 0.1), radius: 0.4, speed: 0.5, color: color, seed: 1, strokeSeed: 1,
                                    style: .brush, drag: nil, ncaModel: 0, brush: brush))
        })
    }
}
