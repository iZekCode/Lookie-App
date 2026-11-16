//
//  CalibrationNoteTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
@testable import Lookie

struct CalibrationNoteTests {
    private let good = DistanceHint(.holding(progress: 0.2))
    private let close = DistanceHint(.tooClose)

    @Test func distanceComesFirst() {
        #expect(CalibrationNote.text(step: .finding, hint: close, allPartsSeen: false) == "Mundur sedikit")
        #expect(CalibrationNote.text(step: .catching, hint: close, allPartsSeen: true) == "Mundur sedikit")
        #expect(CalibrationNote.text(step: .filling, hint: close, allPartsSeen: true) == "Mundur sedikit")
        #expect(CalibrationNote.text(step: .releasing, hint: close, allPartsSeen: true) == "Mundur sedikit")
    }

    @Test func inPlaceButHandsMissingAsksToRaiseThem() {
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: false) == CalibrationNote.raiseHands)
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: true) == good.text)
    }

    @Test func eachGameStepHasItsOwnWords() {
        #expect(CalibrationNote.text(step: .catching, hint: good, allPartsSeen: true) == "Tangkap hewannya!")
        #expect(CalibrationNote.text(step: .filling, hint: good, allPartsSeen: true) == "Genggam untuk mengisi cat!")
        #expect(CalibrationNote.text(step: .releasing, hint: good, allPartsSeen: true) == "Buka tanganmu!")
    }

    @Test func quietWhileOpeningAndCountingDown() {
        #expect(CalibrationNote.text(step: .opening, hint: good, allPartsSeen: true) == nil)
        #expect(CalibrationNote.text(step: .countdown(2), hint: good, allPartsSeen: true) == nil)
    }
}
