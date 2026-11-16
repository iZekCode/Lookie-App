//
//  WallScroll.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// How a page of frames scrolls on the wall: it follows a finger, pulls back like rubber past either end, and carries on a little after the finger lets go. The offset is in metres, 0 at the top.
nonisolated struct WallScroll: Sendable {
    private(set) var offset: Float = 0
    private(set) var velocity: Float = 0
    private(set) var isMoving = false
    private var storedLimit: Float

    private static let friction: Float = 0.95
    private static let stiffness: Float = 120
    private static let damping: Float = 2 * stiffness.squareRoot()
    private static let longestStep: Float = 0.1

    var limit: Float {
        get { storedLimit }
        set { storedLimit = newValue.isFinite ? max(newValue, 0) : 0 }
    }

    init(limit: Float) {
        storedLimit = limit.isFinite ? max(limit, 0) : 0
    }

    // Follows the finger; past either end it moves only a third as far.
    mutating func drag(by metres: Float) {
        guard metres.isFinite else { return }
        velocity = 0
        isMoving = false
        var rest = metres
        if offset < 0, rest > 0 {
            let used = min(rest, -offset)
            offset += used
            rest -= used
        } else if offset > storedLimit, rest < 0 {
            let used = min(-rest, offset - storedLimit)
            offset -= used
            rest += used
        }
        guard rest != 0 else { return }
        let target = offset + rest
        let edge = min(max(target, 0), storedLimit)
        offset = edge + (target - edge) / 3
    }

    // The finger lets go while moving this many metres a second.
    mutating func release(velocity speed: Float) {
        velocity = speed.isFinite ? speed : 0
        isMoving = true
    }

    mutating func step(by seconds: Float) {
        guard seconds.isFinite, seconds > 0 else { return }
        let dt = min(seconds, Self.longestStep)
        let edge = min(max(offset, 0), storedLimit)
        let over = offset - edge
        if over != 0 {
            isMoving = true
            velocity += (-Self.stiffness * over - Self.damping * velocity) * dt
            offset += velocity * dt
            let after = offset - min(max(offset, 0), storedLimit)
            if abs(after) < 0.001, abs(velocity) < 0.01 || after * over < 0 {
                offset = min(max(offset, 0), storedLimit)
                velocity = 0
                isMoving = false
            }
        } else if isMoving {
            velocity *= pow(Self.friction, dt * 60)
            offset += velocity * dt
            if abs(velocity) < 0.01, offset >= 0, offset <= storedLimit {
                velocity = 0
                isMoving = false
            }
        }
        if !offset.isFinite { offset = 0; velocity = 0; isMoving = false }
    }
}
