//
//  SettingsStoreTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 23/12/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct SettingsStoreTests {
    private let defaults = UserDefaults(suiteName: "settings-store-tests-\(UUID().uuidString)")!

    private func store(pause: Duration = .seconds(60)) -> SettingsStore {
        SettingsStore(defaults: defaults, pause: pause)
    }

    @Test func startsWithTheStartValuesAndWritesNothing() {
        #expect(store().values == AppSettings())
        #expect(defaults.data(forKey: SettingsStore.key) == nil)
    }

    @Test func savedSettingsComeBackAfterARestart() {
        let store = store()
        store.values.sensitivity = 2.5
        store.values.musicVolume = 0.2
        store.save()
        #expect(self.store().values == store.values)
    }

    @Test func aChangeWithoutASaveIsGoneAfterARestart() {
        store().values.sensitivity = 2.5
        #expect(store().values.sensitivity == 1)
    }

    @Test func revertGoesBackToTheLastSaveAndTellsTheSound() {
        let store = store()
        store.values.musicVolume = 0.2
        store.save()
        var heard: [Float] = []
        store.onChange = { heard.append($0.musicVolume) }
        store.values.musicVolume = 0.9
        store.values.musicVolume = 0.9
        store.values.sensitivity = 3
        store.revert()
        #expect(store.values.musicVolume == 0.2)
        #expect(store.values.sensitivity == 1)
        #expect(heard == [0.9, 0.9, 0.2])
    }

    @Test func aMovingSliderIsWrittenOnceItRests() async throws {
        let store = store(pause: .milliseconds(200))
        for step in 1...10 {
            store.values.musicVolume = Float(step) / 20
            store.saveSoon()
        }
        #expect(defaults.data(forKey: SettingsStore.key) == nil)
        for _ in 0..<500 where defaults.data(forKey: SettingsStore.key) == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(self.store().values.musicVolume == 0.5)
    }

    @Test func revertStopsAWaitingSave() async throws {
        let store = store(pause: .milliseconds(20))
        store.values.sensitivity = 2
        store.saveSoon()
        store.revert()
        try await Task.sleep(for: .milliseconds(200))
        #expect(defaults.data(forKey: SettingsStore.key) == nil)
    }

    @Test func damagedDataStartsOver() {
        defaults.set(Data("not settings".utf8), forKey: SettingsStore.key)
        #expect(store().values == AppSettings())
        defaults.set("text", forKey: SettingsStore.key)
        #expect(store().values == AppSettings())
    }
}
