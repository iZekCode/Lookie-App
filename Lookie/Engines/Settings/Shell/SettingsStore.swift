//
//  SettingsStore.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/12/26.
//

import Foundation
import Observation

// The settings of this iPad, shared by Home and the canvas. A change counts at once; it is only kept for next time after a save. They belong to the iPad, not to the child, so signing out leaves them alone.
@MainActor
@Observable
final class SettingsStore {
    var values: AppSettings {
        didSet {
            if values != oldValue { onChange?(values) }
        }
    }

    @ObservationIgnored var onChange: ((AppSettings) -> Void)?
    @ObservationIgnored private var saved: AppSettings
    @ObservationIgnored private var waiting: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let pause: Duration
    static let key = "settings.values"

    init(defaults: UserDefaults = .standard, pause: Duration = .milliseconds(500)) {
        self.defaults = defaults
        self.pause = pause
        let found = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(AppSettings.self, from: $0) } ?? AppSettings()
        values = found
        saved = found
    }

    static func temporary() -> SettingsStore {
        SettingsStore(defaults: UserDefaults(suiteName: "settings.\(UUID().uuidString)")!)
    }

    func save() {
        waiting?.cancel()
        waiting = nil
        guard values != saved, let data = try? JSONEncoder().encode(values) else { return }
        defaults.set(data, forKey: Self.key)
        saved = values
    }

    // Saves once the changes have stopped for a moment, so a moving slider does not write to disk all the time.
    func saveSoon() {
        waiting?.cancel()
        waiting = Task { [weak self, pause] in
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }

    // Goes back to what was saved last.
    func revert() {
        waiting?.cancel()
        waiting = nil
        values = saved
    }
}
