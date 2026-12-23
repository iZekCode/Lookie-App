//
//  PlaygroundSettingsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 23/12/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct PlaygroundSettingsTests {
    private let defaults = UserDefaults(suiteName: "playground-settings-tests-\(UUID().uuidString)")!

    private func playground(_ store: SettingsStore) -> Playground {
        Playground(templateID: nil, settings: store, pixelsAcross: 256)
    }

    @Test func aNewCanvasStartsWithTheSettingsOfTheIPad() {
        let store = SettingsStore(defaults: defaults)
        store.values.sensitivity = 2.5
        #expect(playground(store).settings.sensitivity == 2.5)
    }

    @Test func aChangeOnTheCanvasIsSharedAtOnceAndSavedWhenItStops() {
        let store = SettingsStore(defaults: defaults, pause: .seconds(60))
        let canvas = playground(store)
        canvas.settings.characterSize = 1.8
        #expect(store.values.characterSize == 1.8)
        #expect(SettingsStore(defaults: defaults).values.characterSize == 1)
        canvas.stop()
        #expect(SettingsStore(defaults: defaults).values.characterSize == 1.8)
    }

    @Test func everyCanvasStartsWithTheCameraPictureOn() {
        let store = SettingsStore(defaults: defaults)
        playground(store).cameraMode = .off
        #expect(playground(store).cameraMode == .overlay)
    }
}
