//
//  CharacterPerch.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// One of the four characters floating along the bottom edge: fast asleep until a buddy comes near, with a ring that fills while a buddy rubs over it.
final class CharacterPerch {
    let root = SCNNode()
    let tool: PaintTool
    let resident: Critter
    private let progressRing: SCNNode
    private var ringScale = Spring1(0)
    private var awake = Spring1(0)
    private var squash = Spring3(SIMD3(1, 1, 1))
    private var clock: Float = 0

    init(tool: PaintTool, at position: SIMD3<Float>) {
        self.tool = tool
        root.simdPosition = position

        let ringMaterial = SCNMaterial()
        ringMaterial.lightingModel = .constant
        ringMaterial.diffuse.contents = UIColor.white
        progressRing = SCNNode(geometry: SCNTorus(ringRadius: CGFloat(CanvasLayout.characterRadius), pipeRadius: 0.024))
        progressRing.geometry?.materials = [ringMaterial]
        progressRing.simdEulerAngles = SIMD3(Float.pi / 2, 0, 0)
        progressRing.simdScale = SIMD3(repeating: 0.001)
        root.addChildNode(progressRing)

        resident = tool.critterKind.make(color: tool.color, at: position)
        resident.sizeScale = CanvasLayout.characterScale
        resident.sleepiness = 1
    }

    var residentRoot: SCNNode { resident.root }

    var isAsleep: Bool { resident.sleepiness > 0.5 }

    func place(at position: SIMD3<Float>) {
        root.simdPosition = position
    }

    func bounce(_ strength: Float = 1) {
        squash.velocity += SIMD3(3, -5, 3) * strength
        resident.react(.surprised, for: 0.5)
    }

    // rubProgress is 0 to 1 while a buddy rubs over this character; buddyDistance is how far the nearest buddy is.
    func update(dt: Float, beatPulse: Float, rubProgress: Float, buddyDistance: Float) {
        clock += dt
        awake.step(to: PerchWake.awakeGoal(buddyDistance: buddyDistance, rubProgress: rubProgress),
                   stiffness: 50, damping: 11, dt: dt)
        resident.sleepiness = PerchWake.sleepiness(awake: awake.value)
        ringScale.step(to: PerchWake.ringGoal(rubProgress: rubProgress), stiffness: 300, damping: 18, dt: dt)
        progressRing.simdScale = SIMD3(repeating: max(ringScale.value, 0.001))
        progressRing.simdEulerAngles = SIMD3(Float.pi / 2, clock * 3, 0)

        squash.step(to: SIMD3(1, 1, 1), stiffness: 260, damping: 9, dt: dt)
        let drift = PerchWake.drift(clock: clock, index: tool.rawValue, wake: 1 - resident.sleepiness)
        resident.update(dt: dt, target: root.simdPosition + drift, visible: true, painting: false, beatPulse: beatPulse)
    }
}
