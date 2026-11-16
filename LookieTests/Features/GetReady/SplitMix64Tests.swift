//
//  SplitMix64Tests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct SplitMix64Tests {
    @Test func sameSeedGivesSameNumbers() {
        var a = SplitMix64(seed: 42)
        var b = SplitMix64(seed: 42)
        for _ in 0..<5 { #expect(a.next() == b.next()) }
    }

    @Test func differentSeedsDiffer() {
        var a = SplitMix64(seed: 1)
        var b = SplitMix64(seed: 2)
        #expect(a.next() != b.next())
    }
}
