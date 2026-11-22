//
//  RealityEasel.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import UIKit
import simd

// The canvas scene drawn with RealityKit: the camera that looks straight at the canvas, the studio light, and the white fabric canvas that fills the window. The fabric shows its photo as it is and the paint is lit by `PaintLook`, the way the SceneKit canvas showed them.
@MainActor
final class RealityEasel {
    static let roomColor = UIColor(red: 0.93, green: 0.92, blue: 0.9, alpha: 1)
    // SceneKit's key was a spot of 300 with the soft light at 0.7 and fill 0.22; to show the characters as bright as SceneKit did (measured on the same canvas picture: within 5 levels on average), RealityKit needs the key twice as strong and the soft light half again.
    static let keyStrength: Float = 600
    static let softStrength: Float = 1.5
    // RealityKit's tone step leaves the lit characters greyer than SceneKit did; their colours are made this much more vivid to match (measured over the characters' pixels: saturation 0.586 against SceneKit's 0.587, brightness 0.717 against 0.726).
    static let characterSaturation: Float = 1.6

    let root = Entity()
    let camera = Entity()
    // The light the lit things on the canvas take (the characters and the paint drops): SceneKit's key spot from above the front, the soft studio light and a plain fill.
    let studio: RealityStudioLight
    private(set) var layout = CanvasLayout()
    private let board = ModelEntity()

    init(paint: Entity) {
        var lens = PerspectiveCameraComponent()
        lens.fieldOfViewInDegrees = 34
        lens.near = 0.1
        lens.far = 50
        camera.components.set(lens)
        root.addChild(camera)
        studio = RealityStudioLight(in: root, keyFrom: SIMD3(0, 7, 6), keyStrength: Self.keyStrength, softStrength: Self.softStrength)

        let size = CanvasLayout.canvasSize
        board.model = ModelComponent(mesh: .generatePlane(width: size.x, height: size.y), materials: [Self.fabric()])
        board.position = SIMD3(CanvasLayout.canvasCenter.x, CanvasLayout.canvasCenter.y, CanvasLayout.canvasZ)
        root.addChild(board)
        root.addChild(paint)
        fit(size: CGSize(width: 1600, height: 1000))
    }

    func fit(size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        layout.fit(width: Float(size.width), height: Float(size.height))
        camera.position = SIMD3(0, CanvasLayout.cameraY, layout.cameraDistance)
    }

    func shakeCamera(_ jolt: Float) {
        camera.position = SIMD3(Float.random(in: -jolt...jolt), CanvasLayout.cameraY + Float.random(in: -jolt...jolt),
                                layout.cameraDistance)
    }

    func setBoardVisible(_ visible: Bool) {
        board.isEnabled = visible
    }

    var isBoardVisible: Bool { board.isEnabled }

    func photoBooth(paint: Entity) -> CanvasPhotoBooth {
        CanvasPhotoBooth(board: board, paint: paint)
    }

    // The fabric photo laid over the whole canvas and cropped to fill it the way the design does, shown as it is.
    static func fabric(boardAspect: Float = CanvasLayout.canvasSize.x / CanvasLayout.canvasSize.y) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        guard let image = UIImage(named: "canvasFabric"), let texture = RealityRoomKit.texture(of: image) else {
            material.color = .init(tint: .white)
            return material
        }
        let imageAspect = Float(image.size.width / max(image.size.height, 1))
        let fill = SIMD2<Float>(min(boardAspect / imageAspect, 1), min(imageAspect / boardAspect, 1))
        material.color = .init(tint: .white, texture: RealityRoomKit.texture(texture, clamp: true))
        material.textureCoordinateTransform = .init(offset: (SIMD2(1, 1) - fill) / 2, scale: fill)
        return material
    }
}
