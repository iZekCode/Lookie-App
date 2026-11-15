//
//  RoomLightRig.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import UIKit

// The small light for the things in a baked room that move (animals, frames): one sun-like light, a soft light from everywhere and a warm glow that grows when the sun is weak.
final class RoomLightRig {
    private let lightScale = 800.0, ambientScale = 600.0
    private let glowScale = 300.0, glowColor = SIMD3<Double>(1, 0.85, 0.65)

    private let lightNode = SCNNode(), ambientNode = SCNNode(), glowNode = SCNNode()

    init(in root: SCNNode) {
        lightNode.light = SCNLight()
        lightNode.light?.type = .directional
        ambientNode.light = SCNLight()
        ambientNode.light?.type = .ambient
        glowNode.light = SCNLight()
        glowNode.light?.type = .ambient
        root.addChildNode(lightNode)
        root.addChildNode(ambientNode)
        root.addChildNode(glowNode)
    }

    // Sets the lights for a look; call it inside an `SCNTransaction` to fade.
    func apply(_ look: RoomLook) {
        set(lightNode, direction: look.light.direction, color: look.light.color, intensity: look.light.strength * lightScale)
        set(ambientNode, direction: nil, color: look.ambient.color, intensity: look.ambient.strength * ambientScale)
        set(glowNode, direction: nil, color: glowColor, intensity: (1 - min(max(look.light.strength, 0), 1)) * glowScale)
    }

    private func set(_ node: SCNNode, direction: SIMD3<Double>?, color: SIMD3<Double>, intensity: Double) {
        if let d = direction {
            node.position = SCNVector3Zero
            node.look(at: SCNVector3(d.x, d.y, d.z))
        }
        node.light?.intensity = intensity
        node.light?.color = UIColor(red: color.x, green: color.y, blue: color.z, alpha: 1)
    }
}
