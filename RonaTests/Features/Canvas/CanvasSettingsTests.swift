//
//  CanvasSettingsTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Rona

struct CanvasSettingsTests {
    @Test func startsWithFullSoundNormalReachAndTheCameraPictureHidden() {
        let settings = CanvasSettings()
        #expect(settings.characterSize == 1)
        #expect(settings.sensitivity == 1)
        #expect(settings.volume == 1)
        #expect(settings.showOutline)
        #expect(settings.cameraMode == .off)
    }

    @Test func characterSizeStaysInRange() {
        var settings = CanvasSettings()
        settings.characterSize = 99
        #expect(settings.characterSize == CanvasLayout.brushSizeRange.upperBound)
        settings.characterSize = 0
        #expect(settings.characterSize == CanvasLayout.brushSizeRange.lowerBound)
        settings.characterSize = 1.5
        #expect(settings.characterSize == 1.5)
    }

    @Test func sensitivityStaysInRange() {
        var settings = CanvasSettings()
        settings.sensitivity = 9
        #expect(settings.sensitivity == CanvasSettings.sensitivityRange.upperBound)
        settings.sensitivity = 0.2
        #expect(settings.sensitivity == CanvasSettings.sensitivityRange.lowerBound)
        settings.sensitivity = 2
        #expect(settings.sensitivity == 2)
    }

    @Test func volumeStaysInRange() {
        var settings = CanvasSettings()
        settings.volume = 4
        #expect(settings.volume == 1)
        settings.volume = -1
        #expect(settings.volume == 0)
    }
}
