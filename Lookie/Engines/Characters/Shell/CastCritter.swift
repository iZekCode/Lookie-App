//
//  CastCritter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import simd

// One of the four Blender characters (snail, ladybug, butterfly, bee): the designer's model rests with its calm clip and moves with its travel clip, and it turns a little towards the way it goes.
final class CastCritter: Critter {
    private let look: CastLook
    private let animal: CastModels.Animal?
    private let holder = SCNNode()
    private var moveBlend: Float = 0
    private var turn: Float = 0
    private var holdTime: Float = 0
    private var frameDT: Float = 1.0 / 60.0

    init(kind: CritterKind, color: SIMD3<Float>, at start: SIMD3<Float>) {
        look = CastLook.look(for: kind)
        animal = CastModels.shared.animal(for: kind)
        super.init(kind: kind, color: color, at: start, accentLift: 0.3)

        holder.simdScale = SIMD3(repeating: look.scale)
        holder.simdPosition = -look.centre * look.scale
        squashNode.addChildNode(holder)
        if let animal {
            holder.addChildNode(animal.node)
            for player in animal.resting + animal.moving { player.play() }
            setBlend(0)
        } else {
            holder.addChildNode(Toybox.node(SCNSphere(radius: 1), bodyMaterial, at: SIMD3(0, look.centre.y, 0)))
        }
    }

    override var followStiffness: Float { look.followStiffness }
    override var followDamping: Float { look.followDamping }
    override var bob: Float { sin(clock * look.bobRate) * look.bobHeight }

    override func flare(_ amount: Float) {
        squash.velocity += SIMD3(0, 2, 0) * amount
    }

    override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {
        frameDT = dt
        holdTime = Ooze.holdTime(after: holdTime, pressing: painting && !hidden, planarSpeed: speed, dt: dt)
        let goal = CastLook.moveBlend(speed: speed)
        moveBlend += (goal - moveBlend) * min(1, dt * 6)
        setBlend(moveBlend)
        let pace = max(0.05, 1 - 0.95 * sleepiness)
        for player in (animal?.resting ?? []) + (animal?.moving ?? []) { player.speed = CGFloat(pace) }

        let lookAt = max(-0.5, min(0.5, position.velocity.x * 0.15))
        turn += (lookAt - turn) * min(1, dt * 6)
        holder.simdEulerAngles = SIMD3(0, turn, 0)
    }

    // Holding the character still while it paints makes the paint ooze outward from it, more and more the longer you hold.
    override func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] {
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

    private func setBlend(_ amount: Float) {
        for player in animal?.resting ?? [] { player.blendFactor = CGFloat(1 - amount) }
        for player in animal?.moving ?? [] { player.blendFactor = CGFloat(amount) }
    }
}
