//
//  AutosaveClock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation

// Says when the painting should be saved by itself: every few seconds, only when the paint changed, and never while a save is still being written.
nonisolated struct AutosaveClock: Equatable, Sendable {
    static let interval: Float = 5

    private var waited: Float = 0
    private(set) var savedRevision: Int?

    mutating func advance(by dt: Float, revision: Int, busy: Bool) -> Bool {
        waited += max(dt, 0)
        return waited >= Self.interval && !busy && revision != savedRevision
    }

    mutating func started(revision: Int) {
        waited = 0
        savedRevision = revision
    }

    // A save that did not work is tried again after the usual wait.
    mutating func failed() { savedRevision = nil }
}
