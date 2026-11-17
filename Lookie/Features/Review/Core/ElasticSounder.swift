//
//  ElasticSounder.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import Foundation

// Turns how far and how fast the painting is pulled into one long stretchy "wiii", and a boing when it is let go.
nonisolated struct ElasticSounder {
    static let fullReach: Float = 2
    static let fullSpeed: Float = 4
    static let quietBelow: Float = 0.03
    static let followTime: Float = 0.1
    static let smallestSnap: Float = 0.05

    private var lastStretch: Float = 0
    private var heldStretch: Float = 0
    private var speed: Float = 0
    private var direction: Float = 1
    private var wasPulling = false

    // Call every frame with how far the sheet is pulled from home (in sheet units); gives the sounds to send, often none.
    mutating func update(pulling: Bool, stretch: Float, pan: Float, dt: Float) -> [SfxEvent] {
        guard dt > 0 else { return [] }
        let amount = min(max(stretch / Self.fullReach, 0), 1)
        let rate = (stretch - lastStretch) / dt
        lastStretch = stretch

        if pulling {
            if !wasPulling { speed = 0 }
            let wanted = min(abs(rate) / Self.fullSpeed, 1)
            speed += (wanted - speed) * min(dt / Self.followTime, 1)
            if abs(rate) > 0.05 { direction = rate < 0 ? -1 : 1 }
            heldStretch = amount
            wasPulling = true
            let c = speed < Self.quietBelow ? 0 : speed * direction
            return [SfxEvent(kind: .stretch, a: amount, b: pan, c: c)]
        }

        guard wasPulling else { return [] }
        wasPulling = false
        speed = 0
        var events = [SfxEvent(kind: .stretch, a: -1, b: pan)]
        if heldStretch > Self.smallestSnap { events.append(SfxEvent(kind: .snap, a: heldStretch, b: pan)) }
        return events
    }

    // Forgets everything, for when the page closes; says what to send to quiet the tone.
    mutating func reset() -> [SfxEvent] {
        let wasSounding = wasPulling
        self = ElasticSounder()
        return wasSounding ? [SfxEvent(kind: .stretch, a: -1, b: 0)] : []
    }
}
