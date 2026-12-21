//
//  BackgroundTime.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import UIKit

// Asks iPadOS for a little more time, so a save that started just before the app was left can finish.
@MainActor
final class BackgroundTime {
    private var id = UIBackgroundTaskIdentifier.invalid

    init() {
        id = UIApplication.shared.beginBackgroundTask(withName: "Save painting") { [weak self] in self?.end() }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
