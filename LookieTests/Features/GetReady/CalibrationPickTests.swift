//
//  CalibrationPickTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct CalibrationPickTests {
    @Test func alwaysTwoDifferentKindsThatCarryPaint() {
        for seed in UInt64(0)..<200 {
            var generator = SplitMix64(seed: seed)
            let kinds = CalibrationPick.kinds(using: &generator)
            #expect(kinds.count == 2)
            #expect(Set(kinds).count == 2)
            #expect(kinds.allSatisfy { CritterKind.painters.contains($0) })
        }
    }

    @Test func everyPaintingKindShowsUpAcrossManyPicksAndTheFrogNever() {
        var generator = SplitMix64(seed: 9)
        var seen = Set<CritterKind>()
        for _ in 0..<200 { seen.formUnion(CalibrationPick.kinds(using: &generator)) }
        #expect(seen == Set(CritterKind.painters))
        #expect(!seen.contains(.frog))
    }
}
