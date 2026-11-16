//
//  CalibrationSpeaker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Decides when the calibration voice speaks: a new line once it has stayed for a moment, never over the voice that is still talking, and the same line again as a reminder after a while.
nonisolated struct CalibrationSpeaker: Sendable {
    // A line must stay this long before it is spoken, so a distance hint that flickers is not read out each time.
    static let settle: TimeInterval = 0.4
    static let minGap: TimeInterval = 1
    static let repeatAfter: TimeInterval = 10

    private var candidate: String?
    private var candidateSince: TimeInterval = 0
    private var spoken: String?
    private var spokenAt: TimeInterval = -.infinity

    // The clip to play now, or nil.
    mutating func update(clip: String?, at time: TimeInterval, isSpeaking: Bool) -> String? {
        guard let clip else {
            candidate = nil
            spoken = nil
            return nil
        }
        if clip != candidate {
            candidate = clip
            candidateSince = time
        }
        guard time - candidateSince >= Self.settle, !isSpeaking, time - spokenAt >= Self.minGap else { return nil }
        guard clip != spoken || time - spokenAt >= Self.repeatAfter else { return nil }
        spoken = clip
        spokenAt = time
        return clip
    }
}
