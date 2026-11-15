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
    }

    @Test func inPlaceButHandsMissingAsksToRaiseThem() {
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: false) == CalibrationNote.raiseHands)
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: true) == good.text)
    }

    @Test func eachBrushStepHasItsOwnWords() {
        #expect(CalibrationNote.text(step: .catching, hint: good, allPartsSeen: true) == CalibrationNote.catchBrushes)
        #expect(CalibrationNote.text(step: .squeezing, hint: good, allPartsSeen: true) == CalibrationNote.squeezeBrushes)
    }

    @Test func quietWhileOpeningAndCountingDown() {
        #expect(CalibrationNote.text(step: .opening, hint: good, allPartsSeen: true) == nil)
        #expect(CalibrationNote.text(step: .countdown(2), hint: good, allPartsSeen: true) == nil)
    }
}
