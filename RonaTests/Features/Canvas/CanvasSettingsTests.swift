//
//  CanvasSettingsTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Rona

struct CanvasSettingsTests {
    @Test func startsWithSoundCameraAndGuideOn() {
        let settings = CanvasSettings()
        #expect(settings.characterSize == 1)
        #expect(settings.soundOn && settings.showCamera && settings.showOutline)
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
}
