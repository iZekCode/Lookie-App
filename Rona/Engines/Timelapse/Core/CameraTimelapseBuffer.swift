//
//  CameraTimelapseBuffer.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Decides when the next snapshot is due and keeps the count small: when full, every other frame goes and snapshots slow down, so a long sitting still spans start to finish.
nonisolated struct CameraTimelapseBuffer: Sendable {
    static let maxFrames = 360
    private(set) var interval: Double
    private(set) var frames: [Data] = []
    private var lastShot: Double?

    init(interval: Double = 0.5) { self.interval = interval }

    func isDue(at time: Double) -> Bool {
        guard let lastShot else { return true }
        return time - lastShot >= interval
    }

    mutating func append(_ frame: Data, at time: Double) {
        lastShot = time
        frames.append(frame)
        if frames.count >= Self.maxFrames {
            frames = frames.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)
            interval *= 2
        }
    }

    mutating func reset(interval: Double = 0.5) {
        self = CameraTimelapseBuffer(interval: interval)
    }
}
