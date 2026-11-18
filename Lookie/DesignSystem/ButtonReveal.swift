//
//  ButtonReveal.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// Whether a page's buttons show: hidden at first, a tap on the page shows them, another tap hides them, and they hide by themselves a few seconds after the last touch.
nonisolated struct ButtonReveal: Equatable, Sendable {
    static let showFor: TimeInterval = 5

    private(set) var hidesAt: Date?

    mutating func tap(at now: Date) {
        if isShown(at: now) { hidesAt = nil } else { hidesAt = now.addingTimeInterval(Self.showFor) }
    }

    mutating func keepUp(at now: Date) {
        guard isShown(at: now) else { return }
        hidesAt = now.addingTimeInterval(Self.showFor)
    }

    mutating func hide() {
        hidesAt = nil
    }

    func isShown(at now: Date) -> Bool {
        guard let hidesAt else { return false }
        return now < hidesAt
    }
}
