//
//  NicknameStore.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Observation

// Remembers the child's nickname on the iPad; a guest keeps it only here, a signed-in account also saves it online.
@Observable
final class NicknameStore {
    private(set) var value: String?
    // True when a change made while signed in did not reach the server yet.
    private(set) var needsPush: Bool

    @ObservationIgnored private let defaults: UserDefaults
    private static let valueKey = "nickname.value"
    private static let pushKey = "nickname.needsPush"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        value = defaults.string(forKey: Self.valueKey)
        needsPush = defaults.bool(forKey: Self.pushKey)
    }

    // A store that forgets everything when the app closes, for previews and tests.
    static func temporary() -> NicknameStore {
        NicknameStore(defaults: UserDefaults(suiteName: "nickname.\(UUID().uuidString)")!)
    }

    func set(_ value: String?, needsPush: Bool) {
        self.value = value
        self.needsPush = needsPush
        save()
    }

    func markPushed() {
        needsPush = false
        save()
    }

    func clear() {
        set(nil, needsPush: false)
    }

    private func save() {
        if let value { defaults.set(value, forKey: Self.valueKey) } else { defaults.removeObject(forKey: Self.valueKey) }
        defaults.set(needsPush, forKey: Self.pushKey)
    }
}
