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

// Wet oil paint shown with RealityKit: the shared `PaintSimulation` shades it, `paintShow` turns that into the colour the canvas shows, and a plane shows that picture as it is.
@MainActor
final class RealityPaintLayer {
    let entity = ModelEntity()

    // How far the colour is lifted towards white (in screen terms), tuned so the four colours land within about 10 levels of the SceneKit canvas (red shows 255 43 46 there, 255 50 56 here).
    static let sheen: Float = 0.12

    let simulation: PaintSimulation
    private var pictures: PaintPictures?
    private var shown: LowLevelTexture?
    private var showPipeline: MTLComputePipelineState?
    private(set) var material: UnlitMaterial?

    var isAvailable: Bool { material != nil }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintSimulation.defaultResolution) {
        simulation = PaintSimulation(center: center, size: size, pixelsAcross: pixelsAcross)
        entity.position = SIMD3(center.x, center.y, z)
        guard simulation.isAvailable,
              let albedo = simulation.makeTexture(.rgba8Unorm), let glow = simulation.makeTexture(.rgba8Unorm),
              let normal = simulation.makeTexture(.rgba8Unorm), let roughness = simulation.makeTexture(.rgba8Unorm),
              let device = simulation.device,
              let pipeline = device.makeDefaultLibrary()?.makeFunction(name: "paintShow")
                  .flatMap({ try? device.makeComputePipelineState(function: $0) }),
              let shown = try? LowLevelTexture(descriptor: .init(pixelFormat: .rgba16Float, width: simulation.width,
                                                                 height: simulation.height, depth: 1, mipmapLevelCount: 1,
                                                                 textureUsage: [.shaderRead, .shaderWrite])),
              let material = Self.material(shown) else { return }
        pictures = PaintPictures(albedo: albedo, glow: glow, normal: normal, roughness: roughness)
        self.shown = shown
        showPipeline = pipeline
        self.material = material
        entity.model = ModelComponent(mesh: .generatePlane(width: size.x, height: size.y), materials: [material])
    }

    // Shows the paint picture as it is, with no light or tone change, see-through where there is no paint.
    private static func material(_ shown: LowLevelTexture) -> UnlitMaterial? {
        guard let resource = try? TextureResource(from: shown) else { return nil }
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: .white, texture: .init(resource))
        var alpha = MaterialParameters.Texture(resource)
        alpha.swizzle = MTLTextureSwizzleChannels(red: .alpha, green: .alpha, blue: .alpha, alpha: .alpha)
        material.blending = .transparent(opacity: .init(scale: 1, texture: alpha))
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
        guard let pictures, let shown, let showPipeline else { return }
        simulation.update(dt: dt, into: { _ in pictures }, then: { commands in
            guard let encoder = commands.makeComputeCommandEncoder() else { return }
            var sheen = Self.sheen
            encoder.setComputePipelineState(showPipeline)
            encoder.setTexture(pictures.albedo, index: 0)
            encoder.setTexture(pictures.normal, index: 1)
            encoder.setTexture(shown.replace(using: commands), index: 2)
            encoder.setBytes(&sheen, length: MemoryLayout<Float>.stride, index: 0)
            let width = pictures.albedo.width, height = pictures.albedo.height
            encoder.dispatchThreadgroups(MTLSize(width: (width + 15) / 16, height: (height + 15) / 16, depth: 1),
                                         threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
            encoder.endEncoding()
        })
    }
}
