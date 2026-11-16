//
//  PourArcTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct PourArcTests {
    private let from = SIMD2<Float>(0.2, 0.5)
    private let to = SIMD2<Float>(0.8, 0.5)

    @Test func startsAtTheAnimalAndEndsAtTheBucket() {
        #expect(PourArc.point(from: from, to: to, t: 0, lift: 0.2) == from)
        #expect(simd_length(PourArc.point(from: from, to: to, t: 1, lift: 0.2) - to) < 0.0001)
    }

    @Test func humpsUpTheScreen() {
        let middle = PourArc.point(from: from, to: to, t: 0.5, lift: 0.2)
        #expect(abs(middle.x - 0.5) < 0.0001)
        #expect(abs(middle.y - 0.3) < 0.0001)
    }
}
