//
//  CalibrationStudio.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import UIKit

// The see-through look shared by the two 3D layers of calibration: a straight-on camera where one scene unit is one picture height, and the canvas's soft light.
enum CalibrationStudio {
    // Sets the scene up and gives back its camera.
    static func prepare(_ scene: SCNScene) -> SCNNode {
        scene.background.contents = UIColor.clear
        scene.lightingEnvironment.contents = Studio.environment()
        scene.lightingEnvironment.intensity = 0.7

        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = 0.5
        camera.zNear = 0.1
        camera.zFar = 20
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.exposureOffset = -0.5
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.simdPosition = SIMD3(0, 0, 5)
        scene.rootNode.addChildNode(cameraNode)

        let key = SCNLight()
        key.type = .directional
        key.intensity = 500
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.simdPosition = SIMD3(0, 3, 6)
        keyNode.simdLook(at: .zero)
        scene.rootNode.addChildNode(keyNode)

        let fill = SCNLight()
        fill.type = .ambient
        fill.intensity = 220
        let fillNode = SCNNode()
        fillNode.light = fill
        scene.rootNode.addChildNode(fillNode)
        return cameraNode
    }
}
