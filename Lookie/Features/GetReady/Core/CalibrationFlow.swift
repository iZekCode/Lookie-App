//
//  CalibrationFlow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
import simd

// Walks the child through calibration: the eye opens, the iPad sees the whole upper body, both hands catch an animal, each fist fills the paint bucket on its side, open hands let the animals go, then it counts down.
nonisolated struct CalibrationFlow: Sendable {
    static let openDuration: TimeInterval = 1.2
    static let findHold: TimeInterval = 0.8
    static let catchRadius: Float = 0.15
    static let followRadius: Float = 0.3
    static let dropAfter: TimeInterval = 0.6
    static let openHold: TimeInterval = 0.4
    static let fistFramesNeeded = 2
    static let countdownFrom = 3
    static let bucketCount = 2
    static let startSpots: [SIMD2<Float>] = [SIMD2(0.30, 0.38), SIMD2(0.70, 0.38)]

    private(set) var step: CalibrationStep = .opening
    private(set) var critters: [CalibrationCritter] = []
    // One bucket for each hand: index 0 is the left one on the picture, 1 the right one.
    private(set) var fills = Array(repeating: PaintBucketFill(), count: CalibrationFlow.bucketCount)
    private let kinds: [CritterKind]
    private var generator: SplitMix64
    private var stepStart: TimeInterval
    private var lastTime: TimeInterval
    private var foundSince: TimeInterval?
    private var openSince: TimeInterval?

    init(kinds: [CritterKind] = [.ladybug, .butterfly], seed: UInt64 = 1, startedAt time: TimeInterval = 0) {
        self.kinds = kinds
        generator = SplitMix64(seed: seed)
        stepStart = time
        lastTime = time
    }

    @discardableResult
    mutating func update(_ reading: CalibrationReading, at time: TimeInterval) -> [CalibrationCue] {
        let dt = Float(min(max(time - lastTime, 0), 0.1))
        lastTime = time
        var cues: [CalibrationCue] = []
        switch step {
        case .done:
            break
        case .opening:
            if time - stepStart >= Self.openDuration { enter(.finding, at: time) }
        case .finding:
            if reading.inBand && reading.allPartsSeen {
                let since = foundSince ?? time
                foundSince = since
                if time - since >= Self.findHold {
                    critters = zip(kinds.prefix(2), Self.startSpots).map { kind, spot in
                        CalibrationCritter(kind: kind, start: spot, using: &generator)
                    }
                    enter(.catching, at: time)
                    cues.append(.found)
                }
            } else {
                foundSince = nil
            }
        case .catching:
            cues += moveCritters(reading, at: time, dt: dt)
            if !critters.isEmpty && critters.allSatisfy(\.isHeld) { enter(.filling, at: time) }
        case .filling:
            cues += moveCritters(reading, at: time, dt: dt)
            cues += pour(dt: dt)
            if fills.allSatisfy(\.isFull) {
                enter(.releasing, at: time)
                cues.append(.filled)
            }
        case .releasing:
            cues += moveCritters(reading, at: time, dt: dt)
            if critters.contains(where: { $0.isHeld && $0.isFist }) {
                openSince = nil
            } else {
                let since = openSince ?? time
                openSince = since
                if time - since >= Self.openHold {
                    enter(.countdown(Self.countdownFrom), at: time)
                    cues += [.released, .tick]
                }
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

    // Free animals fly, a hand near one catches it, and a held one follows its hand and drops when the hand is gone for a moment.
    private mutating func moveCritters(_ reading: CalibrationReading, at time: TimeInterval, dt: Float) -> [CalibrationCue] {
        var cues: [CalibrationCue] = []
        var free = Array(reading.hands.indices)

        func nearest(to point: SIMD2<Float>, within radius: Float) -> Int? {
            let close = free.map { ($0, CalibrationHand.distance(reading.hands[$0].position, point, aspect: reading.aspect)) }
                .filter { $0.1 <= radius }
            guard let best = close.min(by: { $0.1 < $1.1 }) else { return nil }
            free.removeAll { $0 == best.0 }
            return best.0
        }

        for i in critters.indices where critters[i].isHeld {
            if let hand = nearest(to: critters[i].position, within: Self.followRadius) {
                critters[i].position = reading.hands[hand].position
                critters[i].lastSeen = time
                critters[i].isFist = reading.hands[hand].isFist
                critters[i].fistFrames = critters[i].isFist ? critters[i].fistFrames + 1 : 0
            } else {
                critters[i].isFist = false
                critters[i].fistFrames = 0
                if time - critters[i].lastSeen > Self.dropAfter {
                    critters[i].drop(using: &generator)
                    cues.append(.dropped)
                }
            }
        }
        for i in critters.indices where !critters[i].isHeld {
            critters[i].wander.step(dt: dt, using: &generator)
            critters[i].position = critters[i].wander.position
            if let hand = nearest(to: critters[i].position, within: Self.catchRadius) {
                critters[i].isHeld = true
                critters[i].position = reading.hands[hand].position
                critters[i].isFist = reading.hands[hand].isFist
                critters[i].fistFrames = 0
                critters[i].lastSeen = time
                critters[i].bucket = Self.bucket(forCatchAt: critters[i].position.x, taken: Set(critters.compactMap(\.bucket)))
                cues.append(.caught)
            }
        }
        return cues
    }

    // A caught animal pours into the bucket on the side of the picture where it was caught; if the other animal already has that bucket, it takes the other one.
    static func bucket(forCatchAt x: Float, taken: Set<Int>) -> Int {
        let preferred = x < 0.5 ? 0 : 1
        return taken.contains(preferred) ? 1 - preferred : preferred
    }

    private mutating func pour(dt: Float) -> [CalibrationCue] {
        var cues: [CalibrationCue] = []
        for i in critters.indices where critters[i].isPouring {
            guard let bucket = critters[i].bucket else { continue }
            fills[bucket].pour(critters[i].kind, dt: dt)
            if !critters[i].hasPoured {
                critters[i].hasPoured = true
                cues.append(.poured)
            }
        }
        return cues
    }

    private mutating func enter(_ next: CalibrationStep, at time: TimeInterval) {
        step = next
        stepStart = time
        foundSince = nil
        openSince = nil
    }
}
