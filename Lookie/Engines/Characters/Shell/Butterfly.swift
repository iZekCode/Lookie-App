//
//  Butterfly.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The blue butterfly: big wings that flap lazily and fast while it paints; it banks head first when it travels.
final class Butterfly: Critter {
    private var hinges: [SCNNode] = []
    private var antennae: [SCNNode] = []
    private var flap = WingFlap()

    var flapRate: Float { flap.rate }
    var wingOpen: Float { flap.open }

    init(color: SIMD3<Float> = CritterKind.butterfly.signatureColor, at start: SIMD3<Float>) {
        super.init(kind: .butterfly, color: color, at: start, accentLift: 0.35)
        let dark = Toybox.balloon(SIMD3(0.36, 0.24, 0.22), wobble: 0, roughness: 0.5)
        let cream = Toybox.balloon(SIMD3(1.0, 0.93, 0.8), wobble: 0.003)
        let dot = Toybox.balloon(SIMD3(1, 1, 1), wobble: 0, roughness: 0.4)

        squashNode.addChildNode(Toybox.node(SCNSphere(radius: 0.06), dark, at: SIMD3(0, -0.13, -0.02),
                                            scale: SIMD3(0.8, 1.6, 0.8)))
        let head = SCNNode()
        head.simdPosition = SIMD3(0, 0.03, 0)
        head.addChildNode(Toybox.node(SCNSphere(radius: 0.115), cream))
        squashNode.addChildNode(head)

        for side in [Float(-1), 1] {
            let hinge = SCNNode()
            hinge.simdPosition = SIMD3(side * 0.06, 0.0, -0.05)
            hinge.addChildNode(Toybox.node(SCNSphere(radius: 0.17), bodyMaterial, at: SIMD3(side * 0.15, 0.09, 0),
                                           scale: SIMD3(1.0, 1.15, 0.12)))
            hinge.addChildNode(Toybox.node(SCNSphere(radius: 0.11), accentMaterial, at: SIMD3(side * 0.12, -0.1, 0.004),
                                           scale: SIMD3(0.9, 1.0, 0.12)))
            for (x, y, r) in [(0.19, 0.12, 0.03), (0.12, 0.2, 0.022), (0.13, -0.11, 0.024)] as [(Float, Float, Float)] {
                hinge.addChildNode(Toybox.node(SCNSphere(radius: CGFloat(r)), dot, at: SIMD3(side * x, y, 0.014),
                                               scale: SIMD3(1, 1, 0.4)))
            }
            squashNode.addChildNode(hinge)
            hinges.append(hinge)
        }
        for side in [Float(-1), 1] {
            let pivot = SCNNode()
            pivot.simdPosition = SIMD3(side * 0.045, 0.13, 0.02)
            pivot.addChildNode(Toybox.node(SCNCapsule(capRadius: 0.006, height: 0.1), dark, at: SIMD3(0, 0.05, 0)))
            pivot.addChildNode(Toybox.node(SCNSphere(radius: 0.017), dark, at: SIMD3(0, 0.105, 0)))
            pivot.simdEulerAngles = SIMD3(0, 0, -side * 0.4)
            squashNode.addChildNode(pivot)
            antennae.append(pivot)
        }
        addFace(eyes: [EyeSpot(position: SIMD3(-0.048, 0.04, 0.098), yaw: -0.22, browSign: -1),
                       EyeSpot(position: SIMD3(0.048, 0.04, 0.098), yaw: 0.22, browSign: 1)],
                eyeRadius: 0.05, mouth: SIMD3(0, -0.025, 0.11), mouthRadius: 0.018,
                cheeks: [SIMD3(-0.085, -0.005, 0.08), SIMD3(0.085, -0.005, 0.08)], parent: head)
    }

    override var bob: Float { sin(clock * 2.4) * 0.05 }
    override var facesMotion: Bool { true }
    override var heading: Heading { Heading(idle: 0, right: -1.15, left: 1.15, axis: SIMD3(0, 0, 1), restPitch: 0.1, pitch: 0.5) }

    override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {
        flap.step(painting: painting, beatPulse: beatPulse, dt: dt)
        for (k, hinge) in hinges.enumerated() {
            let side: Float = k == 0 ? -1 : 1
            hinge.simdScale = SIMD3(0.15 + 0.85 * flap.open, 1, 1)
            hinge.simdEulerAngles = SIMD3(0, 0, side * 0.2 * (1 - flap.open))
        }
        for (k, antenna) in antennae.enumerated() {
            let side: Float = k == 0 ? -1 : 1
            antenna.simdEulerAngles = SIMD3(sin(clock * 3 + Float(k)) * 0.2, 0,
                                            -side * 0.4 + sin(clock * 2.1 + Float(k) * 2) * 0.25)
        }
    }
}
