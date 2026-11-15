//
//  RomAxisTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
@testable import Lookie

struct RomAxisTests {
    @Test func fiveEvenStepsCoverTheNumbers() {
        #expect(RomAxis.ticks(for: [130, 132, 131.3, 133.1, 136, 134.8]) == [130, 132, 134, 136, 138])
    }

    @Test func theTopLineAlwaysReachesTheBiggestNumber() {
        let ticks = RomAxis.ticks(for: [131, 138.9])
        #expect(ticks.count == 5)
        #expect(ticks.first! <= 131)
        #expect(ticks.last! >= 138.9)
    }

    @Test func oneNumberStillGetsFiveLines() {
        let ticks = RomAxis.ticks(for: [120])
        #expect(ticks == [120, 121, 122, 123, 124])
    }

    @Test func wideNumbersUseBiggerSteps() {
        #expect(RomAxis.ticks(for: [40, 170]) == [0, 50, 100, 150, 200])
    }

    @Test func noNumbersGiveNoLines() {
        #expect(RomAxis.ticks(for: []).isEmpty)
    }
}
