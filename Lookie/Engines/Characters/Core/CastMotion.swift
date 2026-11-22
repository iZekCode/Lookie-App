//
//  CastMotion.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import simd

// The extra motion of a Blender character on top of `CritterMotion`: how much its travel clip shows over its calm clip, how far it turns towards the way it goes, and how long it has been held still while painting (which makes the paint ooze).
nonisolated struct CastMotion: Sendable {
    private(set) var moveBlend: Float = 0
    private(set) var turn: Float = 0
    private(set) var holdTime: Float = 0
    private(set) var frameDT: Float = 1.0 / 60.0

    mutating func update(dt: Float, painting: Bool, hidden: Bool, speed: Float, velocityX: Float) {
        frameDT = dt
        holdTime = Ooze.holdTime(after: holdTime, pressing: painting && !hidden, planarSpeed: speed, dt: dt)
        moveBlend += (CastLook.moveBlend(speed: speed) - moveBlend) * min(1, dt * 6)
        let lookAt = max(-0.5, min(0.5, velocityX * 0.15))
        turn += (lookAt - turn) * min(1, dt * 6)
    }

    // Holding the character still while it paints makes the paint ooze outward from it, more and more the longer you hold.
    func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] {
        let flow = Ooze.flow(holdTime: holdTime)
        guard flow > 0 else { return [] }
        let swell = Ooze.swell(holdTime: holdTime)
        var style = BrushStyle.oil
        style.impasto = 1
        style.bristles = 0
        style.amount = Ooze.amount(flow: flow, swell: swell)
        let rays = 8
        let reach = (0.08 + 0.12 * swell) * flow
        return (0..<rays).map { k in
            let angle = Float(k) / Float(rays) * 2 * .pi
            let outward = SIMD2(cos(angle), sin(angle))
            return BrushDab(from: point, to: point + outward * reach, radius: radius * 0.6 * (1 + 0.5 * swell),
                            speed: Ooze.speed, style: style, drag: outward * Ooze.speed * frameDT * flow)
        }
    }
}
