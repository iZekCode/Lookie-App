//
//  CelebrationTimer.swift
//  Lookie
//
//  Created by Rizki Laeli on 18/11/26.
//

import Foundation

// Decides when the "you did it" pop-up may appear: right after the picture is finished, once the guide's voice has stopped talking, and only once per finish.
nonisolated struct CelebrationTimer: Sendable {
    static let pause: Float = 0.1
    static let patience: Float = 5

    private var waited: Float = 0
    private(set) var shown = false

    // `shown` is true for a painting that had its pop-up before the app was closed.
    init(shown: Bool = false) {
        self.shown = shown
    }

    // Call every frame. Returns true on the one frame the pop-up should appear.
    mutating func update(dt: Float, finished: Bool, voiceSpeaking: Bool) -> Bool {
        guard finished else {
            waited = 0
            shown = false
            return false
        }
        guard !shown else { return false }
        waited += max(dt, 0)
        guard waited >= Self.pause, !voiceSpeaking || waited >= Self.pause + Self.patience else { return false }
        shown = true
        return true
    }
}
