//
//  NoiseSourceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct NoiseSourceTests {
    @Test func valuesStayBetweenMinusOneAndOne() {
        var noise = NoiseSource()
        for _ in 0..<10_000 {
            let x = noise.next()
            #expect(x >= -1 && x <= 1)
        }
    }

    @Test func theSameStartGivesTheSameHiss() {
        var a = NoiseSource()
        var b = NoiseSource()
        for _ in 0..<100 { #expect(a.next() == b.next()) }
    }

    @Test func theHissAveragesAroundZero() {
        var noise = NoiseSource()
        var sum: Float = 0
        for _ in 0..<50_000 { sum += noise.next() }
        #expect(abs(sum / 50_000) < 0.05)
    }
}
