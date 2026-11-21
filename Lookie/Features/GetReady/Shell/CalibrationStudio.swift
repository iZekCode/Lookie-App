//
//  CalibrationStudio.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit

// The see-through look shared by the two 3D layers of calibration: a straight-on camera where one scene unit is one picture height, and the canvas's studio light with its key a little stronger.
@MainActor
final class CalibrationStudio {
    static let exposure = RealityStudioLight.exposure

    let camera = Entity()
    private let studio: RealityStudioLight

    init(in root: Entity) {
        var ortho = OrthographicCameraComponent()
        ortho.near = 0.1
        ortho.far = 20
        ortho.scale = 0.5
        camera.components.set(ortho)
        camera.position = SIMD3(0, 0, 5)
        root.addChild(camera)
        studio = RealityStudioLight(in: root, keyFrom: SIMD3(0, 3, 6), keyStrength: 500)
    }

    // Lets every model under `entity` take the soft light.
    func light(_ entity: Entity) {
        studio.light(entity)
    }
}
