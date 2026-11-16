//
//  CalibrationStepTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
@testable import Lookie

struct CalibrationStepTests {
    @Test func theHatShowsFromFindingOn() {
        #expect(!CalibrationStep.opening.showsHat)
        #expect(CalibrationStep.finding.showsHat)
        #expect(CalibrationStep.catching.showsHat)
        #expect(CalibrationStep.countdown(2).showsHat)
        #expect(CalibrationStep.done.showsHat)
    }

    @Test func animalsShowWhileTheyAreCaughtAndUsedOnly() {
        #expect(CalibrationStep.catching.showsAnimals)
        #expect(CalibrationStep.filling.showsAnimals)
        #expect(CalibrationStep.releasing.showsAnimals)
        #expect(!CalibrationStep.finding.showsAnimals)
        #expect(!CalibrationStep.countdown(3).showsAnimals)
        #expect(!CalibrationStep.done.showsAnimals)
    }

    @Test func theBucketShowsFromFillingThroughTheCountdown() {
        #expect(CalibrationStep.filling.showsBucket)
        #expect(CalibrationStep.releasing.showsBucket)
        #expect(CalibrationStep.countdown(1).showsBucket)
        #expect(!CalibrationStep.catching.showsBucket)
        #expect(!CalibrationStep.done.showsBucket)
    }

    @Test func theBodyFigureStaysOnlyUntilTheAnimalsCome() {
        #expect(CalibrationStep.opening.showsBodyGuide)
        #expect(CalibrationStep.finding.showsBodyGuide)
        #expect(!CalibrationStep.catching.showsBodyGuide)
        #expect(!CalibrationStep.filling.showsBodyGuide)
        #expect(!CalibrationStep.releasing.showsBodyGuide)
        #expect(!CalibrationStep.countdown(3).showsBodyGuide)
        #expect(!CalibrationStep.done.showsBodyGuide)
    }
}
