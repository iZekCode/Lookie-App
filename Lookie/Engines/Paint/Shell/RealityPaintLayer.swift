//
//  RealityPaintLayer.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Metal
import RealityKit
import simd
import UIKit

// Wet oil paint shown with RealityKit: a plane whose lit material reads the pictures the shared `PaintSimulation` shades into every step.
@MainActor
final class RealityPaintLayer {
    let entity = ModelEntity()

    // RealityKit's glow is much stronger than SceneKit's for the same number, so this is lower than `PaintLayer.emission`.
    static let emission: Float = 0.08
    private static let clearCoat: Float = 0.04

    let simulation: PaintSimulation
    private var albedo: LowLevelTexture?
    private var glow: LowLevelTexture?
    private var normal: LowLevelTexture?
    private var roughness: LowLevelTexture?
    private(set) var material: PhysicallyBasedMaterial?

    var isAvailable: Bool { material != nil }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintSimulation.defaultResolution) {
        simulation = PaintSimulation(center: center, size: size, pixelsAcross: pixelsAcross)
        entity.position = SIMD3(center.x, center.y, z)
        guard simulation.isAvailable else { return }
        let width = simulation.width, height = simulation.height
        func picture() -> LowLevelTexture? {
            try? LowLevelTexture(descriptor: .init(pixelFormat: .rgba8Unorm, width: width, height: height, depth: 1,
                                                   mipmapLevelCount: 1, textureUsage: [.shaderRead, .shaderWrite]))
        }
        guard let albedo = picture(), let glow = picture(), let normal = picture(), let roughness = picture(),
              let material = Self.material(albedo: albedo, glow: glow, normal: normal, roughness: roughness) else { return }
        self.albedo = albedo
        self.glow = glow
        self.normal = normal
        self.roughness = roughness
        self.material = material
        entity.model = ModelComponent(mesh: .generatePlane(width: size.x, height: size.y), materials: [material])
    }

    // The paint's lit look, the same as the SceneKit layer's: its colour, see-through where there is no paint, glowing a little, bumpy and shiny.
    static func material(albedo: LowLevelTexture, glow: LowLevelTexture, normal: LowLevelTexture,
                         roughness: LowLevelTexture) -> PhysicallyBasedMaterial? {
        guard let albedoResource = try? TextureResource(from: albedo), let glowResource = try? TextureResource(from: glow),
              let normalResource = try? TextureResource(from: normal),
              let roughnessResource = try? TextureResource(from: roughness) else { return nil }
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: .white, texture: .init(albedoResource))
        var alpha = MaterialParameters.Texture(albedoResource)
        alpha.swizzle = MTLTextureSwizzleChannels(red: .alpha, green: .alpha, blue: .alpha, alpha: .alpha)
        material.blending = .transparent(opacity: .init(scale: 1, texture: alpha))
        material.emissiveColor = .init(color: .white, texture: .init(glowResource))
        material.emissiveIntensity = emission
        material.normal = .init(texture: .init(normalResource))
        material.roughness = .init(scale: 1, texture: .init(roughnessResource))
        material.metallic = .init(floatLiteral: 0)
        material.clearcoat = .init(floatLiteral: clearCoat)
        material.clearcoatRoughness = .init(floatLiteral: 0.45)
        material.writesDepth = false
        return material
    }

    // MARK: Painting

    func stamp(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>,
               speed: Float, seed: Float, style: BrushStyle = .brush, drag moved: SIMD2<Float>? = nil) {
        simulation.stamp(from: a, to: b, radius: radius, color: paint, speed: speed, seed: seed, style: style, drag: moved)
    }

    func erase(at center: SIMD2<Float>, radius: Float, dt: Float) {
        simulation.erase(at: center, radius: radius, dt: dt)
    }

    func recolor(at center: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>) {
        simulation.recolor(at: center, radius: radius, color: paint)
    }

    func clear() { simulation.clear() }

    func update(dt: Float) {
        guard let albedo, let glow, let normal, let roughness else { return }
        simulation.update(dt: dt) { commands in
            PaintPictures(albedo: albedo.replace(using: commands), glow: glow.replace(using: commands),
                          normal: normal.replace(using: commands), roughness: roughness.replace(using: commands))
        }
    }
}
