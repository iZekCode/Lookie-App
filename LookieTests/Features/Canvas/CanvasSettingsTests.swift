//
//  CanvasSettingsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct CanvasSettingsTests {
    @Test func startsWithHalfMusicFullEffectsNormalReachAndTheSeeThroughCameraPictureOn() {
        let settings = CanvasSettings()
        #expect(settings.characterSize == 1)
        #expect(settings.sensitivity == 1)
        #expect(settings.musicVolume == 0.5)
        #expect(settings.effectsVolume == 1)
        #expect(settings.voiceVolume == 1)
        #expect(settings.cameraMode == .overlay)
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

    @Test func eachVolumeStaysInRangeOnItsOwn() {
        var settings = CanvasSettings()
        settings.musicVolume = 4
        #expect(settings.musicVolume == 1)
        settings.musicVolume = -1
        #expect(settings.musicVolume == 0)
        #expect(settings.effectsVolume == 1)
        settings.effectsVolume = 4
        #expect(settings.effectsVolume == 1)
        settings.effectsVolume = -1
        #expect(settings.effectsVolume == 0)
        #expect(settings.musicVolume == 0)
        #expect(settings.voiceVolume == 1)
        settings.voiceVolume = 4
        #expect(settings.voiceVolume == 1)
        settings.voiceVolume = -1
        #expect(settings.voiceVolume == 0)
        #expect(settings.effectsVolume == 0)
    }
}
