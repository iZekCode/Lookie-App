//
//  CalibrationStepTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Testing
@testable import Rona

struct CalibrationStepTests {
    @Test func gearShowsOnlyAfterTheChildIsFound() {
        #expect(!CalibrationStep.finding.showsGear)
        #expect(CalibrationStep.catching.showsGear)
        #expect(CalibrationStep.countdown(2).showsGear)
    }

    @Test func theCameraStaysHiddenOnSetup() {
        #expect(!CalibrationStep.setup.showsCamera)
        #expect(CalibrationStep.opening.showsCamera)
    }
}
