//
//  CalibrationHatScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import simd

// The 3D layer with the beret, kept apart from the animals so the page can put it under the white hand dots while the animals stay in front of everything. An invisible head writes only depth, so the back of the beret (and its inner curve) disappears behind it, as if the hat sat on a head. One scene unit is one picture height.
final class CalibrationHatScene {
    let scene = SCNScene()
    let cameraNode: SCNNode

    private static let beretWidth: Float = 2.1
    // Sizes in shoulder widths: the beret is a little wider than the head and its band sits on the forehead; the invisible head is an ellipsoid a little under the band.
    private static let beretFit: Float = 0.75
    private static let hatAboveNose: Float = 0.26
    private static let headBelowHat: Float = 0.2
    private static let headRadii = SIMD3<Float>(0.32, 0.40, 0.30)
    // A negative tilt lifts the front edge of the beret, so its top faces a little upward.
    private static let beretTilt: Float = -0.12

    private let hatNode = SCNNode()
    private let headNode = SCNNode()
    private var hatSpot: SIMD2<Float>?

    init() {
        cameraNode = CalibrationStudio.prepare(scene)
        if let beret = CalibrationModels.shared.beret() { hatNode.addChildNode(beret) }
        hatNode.isHidden = true
        scene.rootNode.addChildNode(hatNode)

        let head = SCNSphere(radius: 1)
        let hidden = SCNMaterial()
        hidden.lightingModel = .constant
        hidden.colorBufferWriteMask = []
        hidden.writesToDepthBuffer = true
        head.materials = [hidden]
        headNode.name = "headOccluder"
        headNode.geometry = head
        headNode.renderingOrder = -10
        headNode.isHidden = true
        scene.rootNode.addChildNode(headNode)
    }

    // `head` (the nose) and `shoulderWidth` are in picture terms (0 to 1, y down).
    func update(dt: Float, aspect: Float, step: CalibrationStep, head: SIMD2<Float>?, shoulderWidth: Float) {
        guard step.showsHat, let head else {
            hatNode.isHidden = true
            headNode.isHidden = true
            hatSpot = nil
            return
        }
        let width = shoulderWidth * aspect
        let target = CalibrationSpace.scenePoint(head, aspect: aspect) + SIMD2(0, Self.hatAboveNose * width)
        let spot = hatSpot ?? target
        let next = spot + (target - spot) * min(1, dt * 12)
        hatSpot = next
        hatNode.simdPosition = SIMD3(next.x, next.y, 0)
        hatNode.simdScale = SIMD3(repeating: Self.beretFit * width / Self.beretWidth)
        hatNode.eulerAngles = SCNVector3(Self.beretTilt, 0, 0)
        hatNode.isHidden = false
        headNode.simdPosition = SIMD3(next.x, next.y - Self.headBelowHat * width, 0)
        headNode.simdScale = SIMD3(Self.headRadii.x, Self.headRadii.y, Self.headRadii.z) * width
        headNode.isHidden = false
    }
}
