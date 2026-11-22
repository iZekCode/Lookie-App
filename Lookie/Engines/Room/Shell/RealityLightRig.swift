//
//  RealityLightRig.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import CoreGraphics
import RealityKit
import UIKit

// The small light for the things in a RealityKit baked room that move (the animals): one sun-like light, plus a soft light from everywhere that turns warm when the sun is weak.
@MainActor
final class RealityLightRig {
    private let sunLux: Float = 3.2
    private let lightScale = 800.0, ambientScale = 600.0
    private let glowScale = 300.0, glowColor = SIMD3<Double>(1, 0.85, 0.65)

    private let sun = DirectionalLight()
    private let soft = Entity()

    init(in root: Entity) {
        sun.light.intensity = 0
        root.addChild(sun)
        root.addChild(soft)
    }

    // Lets these models (and nothing else) take the soft light.
    func light(_ models: [ModelEntity]) {
        for model in models { model.components.set(ImageBasedLightReceiverComponent(imageBasedLight: soft)) }
    }

    func apply(_ look: RoomLook) async {
        let d = look.light.direction
        sun.look(at: SIMD3(Float(d.x), Float(d.y), Float(d.z)), from: .zero, relativeTo: nil)
        sun.light.color = Self.color(look.light.color)
        sun.light.intensity = Float(look.light.strength * lightScale) * sunLux

        let weak = 1 - min(max(look.light.strength, 0), 1)
        let total = look.ambient.color * look.ambient.strength * ambientScale / 1000 + glowColor * weak * glowScale / 1000
        let brightest = max(total.x, total.y, total.z)
        guard brightest > 0.0001, let image = Self.plainPicture(total / brightest),
              let resource = try? await EnvironmentResource(equirectangular: image, withName: nil) else {
            soft.components.remove(ImageBasedLightComponent.self)
            return
        }
        soft.components.set(ImageBasedLightComponent(source: .single(resource),
                                                     intensityExponent: Float(log2(brightest))))
    }

    private static func color(_ c: SIMD3<Double>) -> UIColor {
        UIColor(red: c.x, green: c.y, blue: c.z, alpha: 1)
    }

    // A small picture of one colour in linear light, to light from every side alike.
    private static func plainPicture(_ c: SIMD3<Double>) -> CGImage? {
        let width = 32, height = 16
        guard let space = CGColorSpace(name: CGColorSpace.linearSRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.setFillColor(CGColor(colorSpace: space, components: [c.x, c.y, c.z, 1]) ?? CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
