//
//  SoundFade.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

// How loud a looping sound is right now: it swells in while something is going on and dies away when it stops.
nonisolated struct SoundFade: Sendable, Equatable {
    var fadeInSeconds: Float = 0.12
    var fadeOutSeconds: Float = 0.25
    private(set) var level: Float = 0

    var isSilent: Bool { level <= 0 }

    // Moves the level toward full (while `active`) or silence, and returns the new level.
    @discardableResult
    mutating func step(active: Bool, dt: Float) -> Float {
        if active {
            level = min(1, level + dt / max(fadeInSeconds, 0.001))
        } else {
            level = max(0, level - dt / max(fadeOutSeconds, 0.001))
        }
        return level
    }
}
