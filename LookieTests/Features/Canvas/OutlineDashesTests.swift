//
//  OutlineDashesTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
import simd
@testable import Lookie

struct OutlineDashesTests {
    private func length(_ dash: [SIMD2<Float>]) -> Float {
        zip(dash, dash.dropFirst()).reduce(0) { $0 + simd_distance($1.0, $1.1) }
    }

    @Test func aStraightLineBecomesEvenDashes() {
        let dashes = OutlineDashes.cut([SIMD2(0, 0), SIMD2(2, 0)], dash: 0.2, gap: 0.1)
        #expect(dashes.count == 7)
        for dash in dashes.dropLast() { #expect(abs(length(dash) - 0.2) < 1e-4) }
        #expect(dashes[0].first == SIMD2(0, 0))
    }

    @Test func gapsSitBetweenDashes() {
        let dashes = OutlineDashes.cut([SIMD2(0, 0), SIMD2(1, 0)], dash: 0.2, gap: 0.1)
        for (a, b) in zip(dashes, dashes.dropFirst()) {
            #expect(abs(simd_distance(a.last!, b.first!) - 0.1) < 1e-4)
        }
    }

    @Test func aCornerKeepsTheDashGoingAroundIt() {
        let dashes = OutlineDashes.cut([SIMD2(0, 0), SIMD2(0.1, 0), SIMD2(0.1, 0.1)], dash: 0.18, gap: 0.14)
        #expect(dashes.count == 1)
        #expect(dashes[0].count == 3)
    }

    @Test func nothingToCutGivesNothing() {
        #expect(OutlineDashes.cut([]).isEmpty)
        #expect(OutlineDashes.cut([SIMD2(1, 1)]).isEmpty)
    }
}
