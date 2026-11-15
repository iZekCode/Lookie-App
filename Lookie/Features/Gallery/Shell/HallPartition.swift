//
//  HallPartition.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import UIKit

// One wooden partition, floor to ceiling, with a white-framed canvas and a little lamp over it.
enum HallPartition {
    // The painting keeps the easel canvas's shape.
    static let artSize = SIMD2<Float>(4.2, 4.2 * CanvasLayout.canvasSize.y / CanvasLayout.canvasSize.x)
    static let artY: Float = 0.55

    static let blankCanvas = UIColor(white: 0.97, alpha: 1)

    static func canvasMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .lambert
        material.diffuse.mipFilter = .linear
        material.diffuse.contents = blankCanvas
        return material
    }

    static func node(at x: Float, canvas: SCNMaterial) -> SCNNode {
        let node = SCNNode()
        node.simdPosition = SIMD3(x, 0, 0)
        node.addChildNode(Toybox.node(SCNBox(width: 5.2, height: 16, length: 0.3, chamferRadius: 0),
                                      wallMaterial, at: SIMD3(0, 0.5, -0.15)))

        let artwork = SCNNode()
        let size = artSize
        let bar: Float = 0.1
        let depth: Float = 0.12
        func piece(_ w: Float, _ h: Float, at p: SIMD2<Float>) {
            artwork.addChildNode(Toybox.node(SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(depth),
                                                    chamferRadius: 0.012), frameMaterial, at: SIMD3(p.x, p.y, depth / 2)))
        }
        let outer = size + SIMD2(repeating: bar * 2)
        piece(outer.x, bar, at: SIMD2(0, (size.y + bar) / 2))
        piece(outer.x, bar, at: SIMD2(0, -(size.y + bar) / 2))
        piece(bar, size.y, at: SIMD2(-(size.x + bar) / 2, 0))
        piece(bar, size.y, at: SIMD2((size.x + bar) / 2, 0))
        let plane = SCNNode(geometry: SCNPlane(width: CGFloat(size.x), height: CGFloat(size.y)))
        plane.geometry?.materials = [canvas]
        plane.simdPosition = SIMD3(0, 0, 0.03)
        artwork.addChildNode(plane)
        artwork.simdPosition = SIMD3(0, artY, 0)
        node.addChildNode(artwork)

        // A slim picture lamp on an arm above the frame, its bulb glowing.
        let lampY = artY + size.y / 2 + 0.45
        node.addChildNode(Toybox.node(SCNBox(width: 0.06, height: 0.06, length: 0.5, chamferRadius: 0.02),
                                      lampMaterial, at: SIMD3(0, lampY, 0.25)))
        node.addChildNode(Toybox.node(SCNCapsule(capRadius: 0.07, height: 1.4), lampMaterial,
                                      at: SIMD3(0, lampY - 0.05, 0.5)))
        node.childNodes.last?.simdEulerAngles = SIMD3(0, 0, .pi / 2)
        node.addChildNode(Toybox.node(SCNBox(width: 1.2, height: 0.02, length: 0.05, chamferRadius: 0.01),
                                      glowMaterial, at: SIMD3(0, lampY - 0.12, 0.5)))
        return node
    }

    private static let wallMaterial: SCNMaterial = {
        let wall = SCNMaterial()
        wall.lightingModel = .physicallyBased
        wall.diffuse.contents = UIColor(red: 0.62, green: 0.46, blue: 0.3, alpha: 1)
        wall.roughness.contents = NSNumber(value: 0.95)
        wall.metalness.contents = NSNumber(value: 0.0)
        return wall
    }()

    private static let frameMaterial: SCNMaterial = {
        let paint = SCNMaterial()
        paint.lightingModel = .physicallyBased
        paint.roughness.contents = NSNumber(value: 0.25)
        paint.metalness.contents = NSNumber(value: 0.0)
        paint.diffuse.contents = UIColor(white: 0.97, alpha: 1)
        return paint
    }()

    private static let lampMaterial: SCNMaterial = {
        let lamp = SCNMaterial()
        lamp.lightingModel = .physicallyBased
        lamp.diffuse.contents = UIColor(white: 0.12, alpha: 1)
        lamp.metalness.contents = NSNumber(value: 0.6)
        lamp.roughness.contents = NSNumber(value: 0.35)
        return lamp
    }()

    private static let glowMaterial: SCNMaterial = {
        let glow = SCNMaterial()
        glow.lightingModel = .constant
        glow.diffuse.contents = UIColor(red: 1, green: 0.95, blue: 0.82, alpha: 1)
        return glow
    }()
}
