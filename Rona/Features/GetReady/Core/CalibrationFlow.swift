//
//  CalibrationFlow.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
import simd

// Walks the child through calibration: the eye opens, the iPad sees the whole upper body, both hands catch a brush and squeeze it, then it counts down.
nonisolated struct CalibrationFlow: Sendable {
    static let openDuration: TimeInterval = 1.2
    static let findHold: TimeInterval = 0.8
    static let catchRadius: Float = 0.13
    static let followRadius: Float = 0.3
    static let dropAfter: TimeInterval = 0.6
    static let fistFramesNeeded = 2
    static let countdownFrom = 3

    private(set) var step: CalibrationStep = .setup
    private(set) var brushes: [CalibrationBrush] = []
    private var stepStart: TimeInterval = 0
    private var foundSince: TimeInterval?

    mutating func start(at time: TimeInterval) {
        guard step == .setup else { return }
        enter(.opening, at: time)
    }

    @discardableResult
    mutating func update(_ reading: CalibrationReading, at time: TimeInterval) -> [CalibrationCue] {
        var cues: [CalibrationCue] = []
        switch step {
        case .setup, .done:
            break
        case .opening:
            if time - stepStart >= Self.openDuration { enter(.finding, at: time) }
        case .finding:
            if reading.inBand && reading.allPartsSeen {
                let since = foundSince ?? time
                foundSince = since
                if time - since >= Self.findHold {
                    brushes = Self.homes(reading).map(CalibrationBrush.init(home:))
                    enter(.catching, at: time)
                    cues.append(.found)
                }
            } else {
                foundSince = nil
            }
        case .catching:
            cues += moveBrushes(reading, at: time, squeezing: false)
            if brushes.allSatisfy(\.isHeld) { enter(.squeezing, at: time) }
        case .squeezing:
            cues += moveBrushes(reading, at: time, squeezing: true)
            if brushes.allSatisfy(\.isSqueezed) {
                enter(.countdown(Self.countdownFrom), at: time)
                cues.append(.tick)
            }
        case .countdown(let shown):
            let left = Self.countdownFrom - Int(time - stepStart)
            if left <= 0 {
                enter(.done, at: time)
            } else if left != shown {
                step = .countdown(left)
                cues.append(.tick)
            }
        }
        return cues
    }

    // Brushes wait a little above and outside each shoulder, where a raised arm reaches.
    static func homes(_ reading: CalibrationReading) -> [SIMD2<Float>] {
        guard let left = reading.leftShoulder, let right = reading.rightShoulder else {
            return [SIMD2(0.25, 0.35), SIMD2(0.75, 0.35)]
        }
        let width = abs(right.x - left.x)
        let centerX = (left.x + right.x) / 2
        let shoulderY = (left.y + right.y) / 2
        let y = clamp(shoulderY - width * reading.aspect * 0.9, 0.12, 0.85)
        return [SIMD2(clamp(centerX - width * 1.3, 0.08, 0.92), y),
                SIMD2(clamp(centerX + width * 1.3, 0.08, 0.92), y)]
    }

    private mutating func moveBrushes(_ reading: CalibrationReading, at time: TimeInterval, squeezing: Bool) -> [CalibrationCue] {
        var cues: [CalibrationCue] = []
        var free = Array(reading.hands.indices)

        func nearest(to point: SIMD2<Float>, within radius: Float) -> Int? {
            let close = free.map { ($0, CalibrationHand.distance(reading.hands[$0].position, point, aspect: reading.aspect)) }
                .filter { $0.1 <= radius }
            guard let best = close.min(by: { $0.1 < $1.1 }) else { return nil }
            free.removeAll { $0 == best.0 }
            return best.0
        }

        for i in brushes.indices where brushes[i].isHeld {
            if let hand = nearest(to: brushes[i].position, within: Self.followRadius) {
                brushes[i].position = reading.hands[hand].position
                brushes[i].lastSeen = time
                brushes[i].fistFrames = reading.hands[hand].isFist ? brushes[i].fistFrames + 1 : 0
                if squeezing, !brushes[i].isSqueezed, brushes[i].fistFrames >= Self.fistFramesNeeded {
                    brushes[i].isSqueezed = true
                    cues.append(.squeezed)
                }
            } else if time - brushes[i].lastSeen > Self.dropAfter {
                brushes[i].drop()
                cues.append(.dropped)
            }
        }
        for i in brushes.indices where !brushes[i].isHeld {
            if let hand = nearest(to: brushes[i].home, within: Self.catchRadius) {
                brushes[i].isHeld = true
                brushes[i].position = reading.hands[hand].position
                brushes[i].lastSeen = time
                cues.append(.caught)
            }
        }
        return cues
    }

    private mutating func enter(_ next: CalibrationStep, at time: TimeInterval) {
        step = next
        stepStart = time
        foundSince = nil
    }

    private static func clamp(_ value: Float, _ low: Float, _ high: Float) -> Float { min(max(value, low), high) }
}
