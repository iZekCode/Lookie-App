//
//  ElasticSounder.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import Foundation

// Turns pulling the painting into a few short, bouncy notes that climb as it stretches and fall as it eases back, soft for a gentle pull and clear only for a hard one, and a boing when it is let go.
nonisolated struct ElasticSounder {
    static let fullReach: Float = 2
    static let fullSpeed: Float = 2
    static let steps = 10
    static let quietBelow: Float = 0.03
    static let followTime: Float = 0.1
    static let smallestSnap: Float = 0.05
    static let breath: Float = 0.1
    static let swirlAbove: Float = 0.5
    static let swirlGap: Float = 0.2

    private var lastStretch: Float = 0
    private var heldStretch: Float = 0
    private var speed: Float = 0
    private var direction: Float = 1
    private var step = 0
    private var sinceNote: Float = 1
    private var sinceSwirl: Float = 1
    private var swirlNote = 0
    private var wasPulling = false

    // Call every frame with how far the sheet is pulled from home (in sheet units); gives the sounds to send, often none.
    mutating func update(pulling: Bool, stretch: Float, pan: Float, dt: Float, handSpeed: Float = 0) -> [SfxEvent] {
        guard dt > 0 else { return [] }
        let amount = min(max(stretch / Self.fullReach, 0), 1)
        let rate = (stretch - lastStretch) / dt
        lastStretch = stretch
        sinceNote += dt
        sinceSwirl += dt

        if pulling {
            if !wasPulling {
                speed = 0
                step = Self.stepIndex(amount)
            }
            let wanted = min(abs(rate) / Self.fullSpeed, 1)
            speed += (wanted - speed) * min(dt / Self.followTime, 1)
            if abs(rate) > 0.05 { direction = rate < 0 ? -1 : 1 }
            heldStretch = amount
            wasPulling = true
            let now = Self.stepIndex(amount)
            guard now != step, speed >= Self.quietBelow, sinceNote >= Self.breath else {
                guard handSpeed > Self.swirlAbove, sinceSwirl >= Self.swirlGap, sinceNote >= Self.breath else { return [] }
                sinceSwirl = 0
                swirlNote += 1
                return [SfxEvent(kind: .swirl, a: Float(swirlNote % 6), b: pan, c: min(handSpeed / 3, 1))]
            }
            step = now
            sinceNote = 0
            return [SfxEvent(kind: .stretch, a: amount, b: pan, c: speed * direction)]
        }

        guard wasPulling else { return [] }
        wasPulling = false
        speed = 0
        if heldStretch > Self.smallestSnap { return [SfxEvent(kind: .snap, a: heldStretch, b: pan)] }
        return []
    }

    mutating func reset() {
        self = ElasticSounder()
    }

    private static func stepIndex(_ amount: Float) -> Int {
        min(Int(amount * Float(steps)), steps - 1)
    }
}
