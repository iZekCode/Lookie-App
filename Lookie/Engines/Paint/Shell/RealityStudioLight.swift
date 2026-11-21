//
//  RealityStudioLight.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import CoreGraphics
import RealityKit
import UIKit

// The studio light the canvas and calibration put on their lit 3D things (the animals, the bucket): one key light from above the front, and the canvas's soft studio picture with a plain soft light from everywhere, at the brightness SceneKit gave them through its camera's exposure.
@MainActor
final class RealityStudioLight {
    // SceneKit's camera showed everything at -0.5 stops.
    static let exposure: Float = 0.707
    // SceneKit's light strength in RealityKit's units (a sun-like light in lux): the same ratio as the rooms' animals.
    private static let luxPerSceneKitUnit: Float = 3.2
    private let soft = Entity()

    // `softStrength` scales the whole soft light (studio picture and fill together).
    init(in root: Entity, keyFrom: SIMD3<Float>, keyStrength: Float, softStrength: Float = 1, ambient: Float = 0.22, studio: Float = 0.7) {
        let key = DirectionalLight()
        key.light.intensity = keyStrength * Self.luxPerSceneKitUnit * Self.exposure
        key.look(at: .zero, from: keyFrom, relativeTo: nil)
        root.addChild(key)
        root.addChild(soft)
        if let image = Self.environment(studio: studio, ambient: ambient),
           let resource = try? EnvironmentResource(equirectangular: image, withName: nil) {
            soft.components.set(ImageBasedLightComponent(source: .single(resource), intensityExponent: log2(Self.exposure * softStrength)))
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

    // The studio picture the canvas is lit by, dimmed to `studio`, with the plain soft light `ambient` added on top, in linear light.
    private static func environment(studio: Float, ambient: Float) -> CGImage? {
        guard let picture = Studio.environment()?.cgImage, let space = CGColorSpace(name: CGColorSpace.linearSRGB) else { return nil }
        let width = picture.width, height = picture.height
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 16, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue
                                          | CGBitmapInfo.byteOrder16Little.rawValue) else { return nil }
        context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return nil }
        let pixels = data.bindMemory(to: Float16.self, capacity: width * height * 4)
        for i in 0..<(width * height) {
            for c in 0..<3 { pixels[i * 4 + c] = Float16(Float(pixels[i * 4 + c]) * studio + ambient) }
        }
        return context.makeImage()
    }
}
