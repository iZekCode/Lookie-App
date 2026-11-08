//
//  ConvexHullTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Rona

struct ConvexHullTests {
    @Test func unitSquareHasAreaOne() {
        let square: [SIMD2<Double>] = [SIMD2(0, 0), SIMD2(1, 0), SIMD2(1, 1), SIMD2(0, 1)]
        #expect(abs(ConvexHull.area(of: square) - 1) < 1e-9)
    }

    @Test func pointsInsideDoNotChangeTheArea() {
        let cloud: [SIMD2<Double>] = [SIMD2(0, 0), SIMD2(2, 0), SIMD2(2, 2), SIMD2(0, 2), SIMD2(1, 1), SIMD2(0.5, 1.5)]
        #expect(abs(ConvexHull.area(of: cloud) - 4) < 1e-9)
    }

    @Test func aLineOrTooFewPointsHaveNoArea() {
        #expect(ConvexHull.area(of: []) == 0)
        #expect(ConvexHull.area(of: [SIMD2(0, 0), SIMD2(1, 1)]) == 0)
        #expect(ConvexHull.area(of: [SIMD2(0, 0), SIMD2(1, 1), SIMD2(2, 2)]) == 0)
    }
}
