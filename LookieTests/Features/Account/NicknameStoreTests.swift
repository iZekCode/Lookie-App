//
//  NicknameStoreTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct NicknameStoreTests {
    private func defaults() -> UserDefaults {
        UserDefaults(suiteName: "nickname-store-tests-\(UUID().uuidString)")!
    }

    @Test func startsEmpty() {
        let store = NicknameStore(defaults: defaults())

        #expect(store.value == nil)
        #expect(!store.needsPush)
    }

    @Test func remembersTheNameAndTheUnsentFlagAfterARestart() {
        let defaults = defaults()
        NicknameStore(defaults: defaults).set("Bintang", needsPush: true)

        let again = NicknameStore(defaults: defaults)

        #expect(again.value == "Bintang")
        #expect(again.needsPush)
    }

    @Test func markingItSentClearsTheFlagOnly() {
        let store = NicknameStore(defaults: defaults())
        store.set("Bintang", needsPush: true)

        store.markPushed()

        #expect(store.value == "Bintang")
        #expect(!store.needsPush)
    }

    @Test func clearingForgetsEverything() {
        let defaults = defaults()
        let store = NicknameStore(defaults: defaults)
        store.set("Bintang", needsPush: true)

        store.clear()

        #expect(store.value == nil)
        #expect(!store.needsPush)
        #expect(NicknameStore(defaults: defaults).value == nil)
    }
}
