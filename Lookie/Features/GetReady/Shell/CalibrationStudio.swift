//
//  CalibrationStudio.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import RealityKit
import UIKit

// The see-through look shared by the two 3D layers of calibration: a straight-on camera where one scene unit is one picture height, one key light from above the front, and the canvas's soft studio light.
@MainActor
final class CalibrationStudio {
    static let exposure: Float = 0.707
    private static let keyLux: Float = 500 * 3.2
    private static let softLight: Float = 0.7
    private static let ambient: Float = 0.22

    let camera = Entity()
    private let soft = Entity()

    init(in root: Entity) {
        var ortho = OrthographicCameraComponent()
        ortho.near = 0.1
        ortho.far = 20
        ortho.scale = 0.5
        camera.components.set(ortho)
        camera.position = SIMD3(0, 0, 5)
        root.addChild(camera)

        let key = DirectionalLight()
        key.light.intensity = Self.keyLux * Self.exposure
        key.look(at: .zero, from: SIMD3(0, 3, 6), relativeTo: nil)
        root.addChild(key)
        root.addChild(soft)
        if let image = Self.environment(),
           let resource = try? EnvironmentResource(equirectangular: image, withName: nil) {
            soft.components.set(ImageBasedLightComponent(source: .single(resource), intensityExponent: log2(Self.exposure)))
        }
    }

    // Lets every model under `entity` take the soft light.
    func light(_ entity: Entity) {
        var stack = [entity]
        while let next = stack.popLast() {
            if next.components.has(ModelComponent.self) {
                next.components.set(ImageBasedLightReceiverComponent(imageBasedLight: soft))
            }
            stack.append(contentsOf: next.children)
        }
    }

    // The studio picture the canvas is lit by, dimmed to its strength, with the plain soft light from everywhere added on top, in linear light.
    private static func environment() -> CGImage? {
        guard let studio = Studio.environment()?.cgImage, let space = CGColorSpace(name: CGColorSpace.linearSRGB) else { return nil }
        let width = studio.width, height = studio.height
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 16, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue
                                          | CGBitmapInfo.byteOrder16Little.rawValue) else { return nil }
        context.draw(studio, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return nil }
        let pixels = data.bindMemory(to: Float16.self, capacity: width * height * 4)
        for i in 0..<(width * height) {
            for c in 0..<3 {
                let v = Float(pixels[i * 4 + c])
                pixels[i * 4 + c] = Float16(v * softLight + ambient)
            }
        }
        return context.makeImage()
    }
}
