//
//  Frog.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The green frog: a round squat body with bulging eyes that sits facing you, puffs its throat with the beat and wobbles its folded back legs when it moves.
final class Frog: Critter {
    private let belly = SCNNode()
    private var legs: [SCNNode] = []
    private var bulbs: [SCNNode] = []
    private var legLag = Spring1(0)

    init(color: SIMD3<Float> = CritterKind.frog.signatureColor, at start: SIMD3<Float>) {
        super.init(kind: .frog, color: color, at: start, accentLift: 0.35)
        let dark = Toybox.balloon(SIMD3(0.1, 0.25, 0.14), wobble: 0, roughness: 0.5)

        squashNode.addChildNode(Toybox.node(SCNSphere(radius: 0.17), bodyMaterial, at: SIMD3(0, -0.03, 0),
                                            scale: SIMD3(1.2, 0.88, 1.0)))
        belly.simdPosition = SIMD3(0, -0.09, 0.09)
        belly.addChildNode(Toybox.node(SCNSphere(radius: 0.12), accentMaterial, scale: SIMD3(1.15, 0.85, 0.8)))
        squashNode.addChildNode(belly)

        for side in [Float(-1), 1] {
            let bulb = Toybox.node(SCNSphere(radius: 0.075), bodyMaterial, at: SIMD3(side * 0.095, 0.115, 0.04))
            squashNode.addChildNode(bulb)
            bulbs.append(bulb)
        }

        for side in [Float(-1), 1] {
            let pivot = SCNNode()
            pivot.simdPosition = SIMD3(side * 0.19, -0.07, -0.01)
            pivot.addChildNode(Toybox.node(SCNSphere(radius: 0.085), bodyMaterial, scale: SIMD3(0.8, 1.0, 1.1)))
            pivot.addChildNode(Toybox.node(SCNSphere(radius: 0.05), accentMaterial, at: SIMD3(side * 0.03, -0.075, 0.07),
                                           scale: SIMD3(1.4, 0.45, 1.5)))
            squashNode.addChildNode(pivot)
            legs.append(pivot)
            squashNode.addChildNode(Toybox.node(SCNSphere(radius: 0.04), accentMaterial,
                                                at: SIMD3(side * 0.09, -0.15, 0.13), scale: SIMD3(1.3, 0.5, 1.5)))
        }

        for side in [Float(-1), 1] {
            squashNode.addChildNode(Toybox.node(SCNSphere(radius: 0.008), dark, at: SIMD3(side * 0.025, 0.06, 0.168)))
        }

        addFace(eyes: [EyeSpot(position: SIMD3(-0.095, 0.135, 0.105), yaw: -0.2, browSign: -1),
                       EyeSpot(position: SIMD3(0.095, 0.135, 0.105), yaw: 0.2, browSign: 1)],
                eyeRadius: 0.052, mouth: SIMD3(0, -0.015, 0.168), mouthRadius: 0.026,
                cheeks: [SIMD3(-0.14, -0.02, 0.12), SIMD3(0.14, -0.02, 0.12)])
    }

    override var followStiffness: Float { 80 }
    override var followDamping: Float { 16 }

    override func flare(_ amount: Float) {
        legLag.velocity += 3 * amount
    }

    override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {
        belly.simdScale = FrogPuff.belly(clock: clock, painting: painting, beatPulse: beatPulse)
        legLag.step(to: FrogPuff.legTarget(velocityX: position.velocity.x), stiffness: 90, damping: 7, dt: dt)
        for (k, leg) in legs.enumerated() {
            let side: Float = k == 0 ? -1 : 1
            leg.simdEulerAngles = SIMD3(0, 0, FrogPuff.legAngle(lag: legLag.value, side: side, painting: painting))
        }
        for (k, bulb) in bulbs.enumerated() {
            bulb.simdScale = SIMD3(repeating: FrogPuff.bulbScale(clock: clock, index: k, beatPulse: beatPulse))
        }
    }
}
