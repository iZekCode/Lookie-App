//
//  LimbBrush.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The brush of a character whose limbs lie flat on the canvas and paint (the ladybug): wiping gathers the limbs into one trailing bundle, holding still makes every limb ooze paint outward.
final class LimbBrush {
    let bundle: LimbBundle
    let limbZ: Float
    private var lastHead: SIMD3<Float>?
    private var smoothVelocity = SIMD2<Float>.zero
    private var holdTime: Float = 0
    private var frameDT: Float = 1.0 / 60.0
    private var spread: Float = 0

    var holdProgress: Float? { Ooze.progress(holdTime: holdTime) }

    init(bundle: LimbBundle, limbZ: Float) {
        self.bundle = bundle
        self.limbZ = limbZ
    }

    // Moves the limbs one frame: flat on the canvas as a star while pressing, a trailing bundle while wiping.
    func animate(dt: Float, velocity: SIMD2<Float>, head: SIMD3<Float>, body: simd_float4x4, scale: Float,
                 clock: Float, beatPulse: Float, pressing: Bool, hidden: Bool) {
        let teleported = lastHead.map { simd_distance(head, $0) > 0.8 } ?? false
        lastHead = head
        frameDT = dt
        smoothVelocity += (velocity - smoothVelocity) * min(1, dt * 8)
        let planarSpeed = simd_length(smoothVelocity)
        let trail = pressing ? smoothStep(Ooze.trailSpeed.lowerBound, Ooze.trailSpeed.upperBound, planarSpeed) : 0
        let streamDirection = planarSpeed > 1e-4 ? -smoothVelocity / planarSpeed : .zero
        holdTime = Ooze.holdTime(after: holdTime, pressing: pressing, planarSpeed: planarSpeed, dt: dt)
        spread += ((pressing ? 1 - trail : 0) - spread) * min(1, dt * 10)
        bundle.simulate(dt: dt, body: body, scale: scale, clock: clock,
                        beatPulse: beatPulse, snap: teleported, press: pressing ? 1 : 0, minZ: limbZ,
                        trail: trail, trailDirection: streamDirection, spread: spread)
        bundle.collectContacts(dt: dt, painting: pressing, scale: scale, contactZ: limbZ + 0.03)
        bundle.rebuild(scale: scale, clock: clock, hidden: hidden)
    }

    // The head never paints: the limbs on the canvas are the brush, and holding still makes them ooze paint outward from the head.
    func dabs(towards head: SIMD2<Float>) -> [BrushDab] {
        let flow = Ooze.flow(holdTime: holdTime)
        let swell = Ooze.swell(holdTime: holdTime)
        var style = BrushStyle.wash
        if flow > 0 { style.amount = Ooze.amount(flow: flow, swell: swell) }
        var result: [BrushDab] = []
        for c in bundle.contacts {
            guard flow > 0 else {
                result.append(BrushDab(from: c.a, to: c.b, radius: c.radius, speed: c.speed, style: .wash, drag: c.drag))
                continue
            }
            let away = (c.a + c.b) * 0.5 - head
            let outward = simd_length(away) > 1e-4 ? simd_normalize(away) : SIMD2<Float>(0, 1)
            let radius = c.radius * (1 + 0.8 * swell)
            let drag = outward * Ooze.speed * frameDT * flow
            result.append(BrushDab(from: c.a, to: c.b, radius: radius, speed: Ooze.speed, style: style, drag: drag))
            let tip = simd_distance(c.a, head) > simd_distance(c.b, head) ? c.a : c.b
            let reach = (0.08 + 0.12 * swell) * flow
            result.append(BrushDab(from: tip, to: tip + outward * reach, radius: radius * 0.9, speed: Ooze.speed,
                                   style: style, drag: drag))
        }
        return result
    }
}
