//
//  PitchTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Rona

struct PitchTests {
    @Test func concertAIs440() {
        #expect(abs(Pitch.hz(69) - 440) < 0.001)
    }

    @Test func anOctaveDoublesThePitch() {
        #expect(abs(Pitch.hz(81) - 2 * Pitch.hz(69)) < 0.01)
    }

    @Test func scalesRiseAndStayBelowTheTopOfHearing() {
        for scale in [Pitch.blipScale, Pitch.noteScale] {
            #expect(scale == scale.sorted())
            #expect(Pitch.hz(scale.last ?? 0) < 12_000)
        }
    }
}
