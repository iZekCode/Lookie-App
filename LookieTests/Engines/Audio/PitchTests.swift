//
//  PitchTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct PitchTests {
    @Test func concertAIs440() {
        #expect(abs(Pitch.hz(69) - 440) < 0.001)
    }

    @Test func anOctaveDoublesThePitch() {
        #expect(abs(Pitch.hz(81) - 2 * Pitch.hz(69)) < 0.01)
    }

    @Test func theBlipScaleRisesAndStaysBelowTheTopOfHearing() {
        #expect(Pitch.blipScale == Pitch.blipScale.sorted())
        #expect(Pitch.hz(Pitch.blipScale.last ?? 0) < 12_000)
    }
}
