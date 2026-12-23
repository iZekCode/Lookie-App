//
//  AppSettingsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct AppSettingsTests {
    @Test func startsWithHalfMusicFullEffectsAndNormalReach() {
        let settings = AppSettings()
        #expect(settings.characterSize == 1)
        #expect(settings.sensitivity == 1)
        #expect(settings.musicVolume == 0.5)
        #expect(settings.effectsVolume == 1)
        #expect(settings.voiceVolume == 1)
    }

    @Test func characterSizeStaysInRange() {
        var settings = AppSettings()
        settings.characterSize = 99
        #expect(settings.characterSize == CanvasLayout.brushSizeRange.upperBound)
        settings.characterSize = 0
        #expect(settings.characterSize == CanvasLayout.brushSizeRange.lowerBound)
        settings.characterSize = 1.5
        #expect(settings.characterSize == 1.5)
    }

    @Test func sensitivityStaysInRange() {
        var settings = AppSettings()
        settings.sensitivity = 9
        #expect(settings.sensitivity == AppSettings.sensitivityRange.upperBound)
        settings.sensitivity = 0.2
        #expect(settings.sensitivity == AppSettings.sensitivityRange.lowerBound)
        settings.sensitivity = 2
        #expect(settings.sensitivity == 2)
    }

    @Test func eachVolumeStaysInRangeOnItsOwn() {
        var settings = AppSettings()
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

    private func read(_ json: String) throws -> AppSettings {
        try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
    }

    @Test func everythingComesBackFromDisk() throws {
        var settings = AppSettings()
        settings.characterSize = 1.7
        settings.sensitivity = 2.4
        settings.musicVolume = 0.1
        settings.effectsVolume = 0.2
        settings.voiceVolume = 0.3
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)) == settings)
    }

    @Test func savedValuesOutOfRangeGoToTheNearestAllowedValue() throws {
        let settings = try read(#"{"characterSize": 50, "sensitivity": -4, "musicVolume": 9, "effectsVolume": -1, "voiceVolume": 2}"#)
        #expect(settings.characterSize == CanvasLayout.brushSizeRange.upperBound)
        #expect(settings.sensitivity == AppSettings.sensitivityRange.lowerBound)
        #expect(settings.musicVolume == 1)
        #expect(settings.effectsVolume == 0)
        #expect(settings.voiceVolume == 1)
    }

    @Test func aDamagedOrMissingValueStartsOverAndTheOthersStay() throws {
        let settings = try read(#"{"characterSize": "big", "sensitivity": 2, "musicVolume": null, "effectsVolume": 1e300}"#)
        #expect(settings.characterSize == 1)
        #expect(settings.sensitivity == 2)
        #expect(settings.musicVolume == AppSettings.defaultMusicVolume)
        #expect(settings.effectsVolume == AppSettings.defaultEffectsVolume)
        #expect(settings.voiceVolume == 1)
        #expect(try read("[1, 2]") == AppSettings())
    }
}
