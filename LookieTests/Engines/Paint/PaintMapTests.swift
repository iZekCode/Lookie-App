//
//  PaintMapTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import Testing
import simd
@testable import Lookie

struct PaintMapTests {
    // Ten by ten squares of 0.1 from (0, 1) at the top left; only the square in the middle column 5, row 5 has paint.
    private func map(_ painted: Set<Int> = [55]) -> PaintMap {
        PaintMap(revision: 1, columns: 10, painted: (0..<100).map(painted.contains), topLeft: SIMD2(0, 1), tile: 0.1)
    }

    @Test func emptyOnlyWithoutAnyPaint() {
        #expect(map([]).isEmpty)
        #expect(!map().isEmpty)
    }

    @Test func touchesOnlyWhenTheSquareIsCovered() {
        let middle = SIMD2<Float>(0.55, 0.45)
        #expect(map().touches(from: middle, to: middle, radius: 0.1))
        #expect(!map().touches(from: middle, to: middle, radius: 0.05))
        #expect(!map().touches(from: middle + SIMD2(0.3, 0), to: middle + SIMD2(0.3, 0), radius: 0.2))
    }

    @Test func aFastStepAcrossThePaintStillTouchesIt() {
        #expect(map().touches(from: SIMD2(0.05, 0.45), to: SIMD2(0.95, 0.45), radius: 0.1))
        #expect(!map().touches(from: SIMD2(0.05, 0.9), to: SIMD2(0.95, 0.9), radius: 0.1))
    }

    @Test func offTheCanvasIsNeverAHit() {
        #expect(!map().touches(from: SIMD2(5, 5), to: SIMD2(6, 6), radius: 0.3))
        #expect(!map([]).touches(from: .zero, to: SIMD2(1, 1), radius: 1))
    }
}
