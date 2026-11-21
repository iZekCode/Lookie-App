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
    private var cast = CastMotion()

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
    override var bobRate: Float { look.bobRate }
    override var bobHeight: Float { look.bobHeight }

    override func flare(_ amount: Float) {
        squash.velocity += SIMD3(0, 2, 0) * amount
    }

    override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {
        cast.update(dt: dt, painting: painting, hidden: hidden, speed: speed, velocityX: position.velocity.x)
        setBlend(cast.moveBlend)
        let pace = max(0.05, 1 - 0.95 * sleepiness)
        for player in (animal?.resting ?? []) + (animal?.moving ?? []) { player.speed = CGFloat(pace) }
        holder.simdEulerAngles = SIMD3(0, cast.turn, 0)
    }

    override func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] {
        cast.holdDabs(at: point, radius: radius)
    }

    private func setBlend(_ amount: Float) {
        for player in animal?.resting ?? [] { player.blendFactor = CGFloat(1 - amount) }
        for player in animal?.moving ?? [] { player.blendFactor = CGFloat(amount) }
    }
}
