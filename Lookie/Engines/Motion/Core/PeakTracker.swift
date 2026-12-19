//
//  PeakTracker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The best value seen for each side, taken over a short running median so one bad camera frame cannot set a record.
nonisolated struct PeakTracker: Codable, Sendable {
    // Only the records are kept on disk: the short window runs on a clock that starts over when the iPad restarts.
    private enum CodingKeys: String, CodingKey { case peaks }

    static let window: Double = 0.3

    private var windows: [Side: [(time: Double, value: Double)]] = [:]
    private(set) var peaks: [Side: Double] = [:]

    // Adds a reading; gives back the current median once the window holds at least three readings.
    @discardableResult
    mutating func add(_ value: Double, at time: Double, key side: Side) -> Double? {
        var recent = windows[side, default: []]
        recent.append((time, value))
        recent.removeAll { time - $0.time > Self.window }
        windows[side] = recent
        guard recent.count >= 3 else { return nil }
        let sorted = recent.map(\.value).sorted()
        let median = sorted[sorted.count / 2]
        peaks[side] = max(peaks[side] ?? -.infinity, median)
        return median
    }
}
