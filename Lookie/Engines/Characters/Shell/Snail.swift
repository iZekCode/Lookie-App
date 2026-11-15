//
//  Snail.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The orange snail: slow and heavy, it oozes after your hand and always shows its side; its shell and eye stalks lag and wobble behind it.
final class Snail: Critter {
    private let shellPivot = SCNNode()
    private var shellLag = Spring3(.zero)
    private var stalks: [(pivot: SCNNode, lag: Spring3)] = []
    private var lastVelocity = SIMD3<Float>.zero

    init(color: SIMD3<Float> = CritterKind.snail.signatureColor, at start: SIMD3<Float>) {
        super.init(kind: .snail, color: color, at: start, accentLift: 0.35)

        let foot = Toybox.node(SCNCapsule(capRadius: 0.07, height: 0.42), accentMaterial,
                               at: SIMD3(0, -0.09, 0), scale: SIMD3(1, 1, 1.15))
        foot.simdEulerAngles = SIMD3(0, 0, Float.pi / 2)
        squashNode.addChildNode(foot)
        squashNode.addChildNode(Toybox.node(SCNSphere(radius: 0.1), accentMaterial,
                                            at: SIMD3(0.15, -0.02, 0.02), scale: SIMD3(1, 1.1, 1)))

        shellPivot.simdPosition = SIMD3(-0.04, -0.04, -0.02)
        squashNode.addChildNode(shellPivot)
        shellPivot.addChildNode(Toybox.node(SCNSphere(radius: 0.15), bodyMaterial,
                                            at: SIMD3(0, 0.12, 0), scale: SIMD3(1, 1, 0.8)))
        let coil = Toybox.balloon(SIMD3(1, 1, 1), wobble: 0, roughness: 0.3)
        coil.diffuse.contents = Paint.platform(SIMD3(1, 0.97, 0.9))
        for (k, r) in [0.115, 0.075, 0.038].enumerated() {
            let ring = Toybox.node(SCNTorus(ringRadius: CGFloat(r), pipeRadius: CGFloat(0.013 - Double(k) * 0.003)), coil,
                                   at: SIMD3(Float(k) * 0.012, 0.12 + Float(k) * 0.008, 0.115))
            ring.simdEulerAngles = SIMD3(Float.pi / 2, 0, 0)
            shellPivot.addChildNode(ring)
        }

        for side: Float in [-1, 1] {
            let pivot = SCNNode()
            pivot.simdPosition = SIMD3(0.16 + side * 0.035, 0.05, 0.05)
            squashNode.addChildNode(pivot)
            pivot.addChildNode(Toybox.node(SCNCapsule(capRadius: 0.014, height: 0.14), accentMaterial,
                                           at: SIMD3(0, 0.06, 0)))
            stalks.append((pivot, Spring3(.zero)))
        }
        let eyeHost = SCNNode()
        squashNode.addChildNode(eyeHost)
        addFace(eyes: [EyeSpot(position: SIMD3(0, 0.15, 0.01), yaw: -0.1, browSign: -1),
                       EyeSpot(position: SIMD3(0, 0.15, 0.01), yaw: 0.1, browSign: 1)],
                eyeRadius: 0.045, mouth: SIMD3(0.17, -0.05, 0.1), mouthRadius: 0.018,
                cheeks: [SIMD3(0.1, -0.03, 0.1), SIMD3(0.23, -0.03, 0.08)], parent: eyeHost)
        for (i, facing) in eyeHost.childNodes.prefix(2).enumerated() {
            facing.removeFromParentNode()
            facing.simdPosition = SIMD3(0, 0.15, 0.01)
            stalks[i].pivot.addChildNode(facing)
        }
    }

    override var followStiffness: Float { 38 }
    override var followDamping: Float { 12 }
    override var leanAmount: Float { 0.4 }
    override var facesMotion: Bool { true }
    override var heading: Heading { Heading(idle: -0.35, right: -0.35, left: -Float.pi + 0.35) }
    override var bob: Float { sin(clock * 1.3) * 0.01 }

    override func flare(_ amount: Float) {
        shellLag.velocity += SIMD3(0, 3, 0) * amount
        for i in stalks.indices { stalks[i].lag.velocity += SIMD3(Float(i) * 2 - 1, 2, 0) * amount }
    }

    override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {
        let accel = SnailWobble.acceleration(velocity: position.velocity, previous: lastVelocity, dt: dt)
        lastVelocity = position.velocity
        shellLag.velocity += SnailWobble.shellKick(acceleration: accel, dt: dt)
        shellLag.step(to: SnailWobble.shellRest(beatPulse: beatPulse), stiffness: 90, damping: 6, dt: dt)
        shellPivot.simdEulerAngles = SnailWobble.shellAngles(lag: shellLag.value)
        for i in stalks.indices {
            stalks[i].lag.velocity += SnailWobble.stalkKick(acceleration: accel, dt: dt)
            stalks[i].lag.step(to: SnailWobble.stalkRest(clock: clock, index: i), stiffness: 60, damping: 4, dt: dt)
            stalks[i].pivot.simdEulerAngles = SnailWobble.stalkAngles(lag: stalks[i].lag.value, index: i)
        }
    }
}
