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

// Wet oil paint shown with RealityKit: the shared `PaintSimulation` shades it, a small GPU step turns that into the colour to show (`PaintShowing`), and a plane shows that picture as it is, with no light or tone change of RealityKit's own.
@MainActor
final class RealityPaintLayer {
    // How the shaded paint becomes the colour on screen.
    enum PaintShowing: Equatable {
        // The colour lifted towards white by this much (in screen terms) and shaded by its bumps (calibration).
        case sheen(Float)
        // Lit the way the SceneKit canvas lit it (see `PaintLook`).
        case look(PaintLook)
    }

    // How far the calibration colour is lifted towards white, tuned so the four colours land within about 10 levels of the SceneKit canvas (red shows 255 43 46 there, 255 50 56 here).
    static let sheen: Float = 0.12

    let entity = ModelEntity()
    let simulation: PaintSimulation
    var showing: PaintShowing {
        didSet { if showing != oldValue { simulation.redraw() } }
    }
    private let size: SIMD2<Float>
    private let center: SIMD2<Float>
    private var pictures: PaintPictures?
    private var shown: LowLevelTexture?
    private var opacity: LowLevelTexture?
    private var sheenPipeline: MTLComputePipelineState?
    private var lookPipeline: MTLComputePipelineState?
    private(set) var material: UnlitMaterial?

    var isAvailable: Bool { material != nil }
    var undoCount: Int { simulation.undoCount }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintSimulation.defaultResolution,
         showing: PaintShowing = .sheen(RealityPaintLayer.sheen)) {
        simulation = PaintSimulation(center: center, size: size, pixelsAcross: pixelsAcross)
        self.showing = showing
        self.size = size
        self.center = center
        entity.position = SIMD3(center.x, center.y, z)
        guard simulation.isAvailable,
              let albedo = simulation.makeTexture(.rgba8Unorm), let glow = simulation.makeTexture(.rgba8Unorm),
              let normal = simulation.makeTexture(.rgba8Unorm), let roughness = simulation.makeTexture(.rgba8Unorm),
              let device = simulation.device, let library = device.makeDefaultLibrary(),
              let sheen = library.makeFunction(name: "paintShow").flatMap({ try? device.makeComputePipelineState(function: $0) }),
              let look = library.makeFunction(name: "paintLook").flatMap({ try? device.makeComputePipelineState(function: $0) }),
              let shown = Self.picture(.rgba16Float, like: simulation), let opacity = Self.picture(.r16Float, like: simulation),
              let material = Self.material(shown, opacity: opacity) else { return }
        pictures = PaintPictures(albedo: albedo, glow: glow, normal: normal, roughness: roughness)
        self.shown = shown
        self.opacity = opacity
        sheenPipeline = sheen
        lookPipeline = look
        self.material = material
        entity.model = ModelComponent(mesh: .generatePlane(width: size.x, height: size.y), materials: [material])
    }

    private static func picture(_ format: MTLPixelFormat, like simulation: PaintSimulation) -> LowLevelTexture? {
        try? LowLevelTexture(descriptor: .init(pixelFormat: format, width: simulation.width, height: simulation.height, depth: 1,
                                               mipmapLevelCount: 1, textureUsage: [.shaderRead, .shaderWrite]))
    }

    // Shows the paint picture as it is, with no light or tone change, see-through where there is no paint. How see-through comes from a picture of its own: RealityKit ignores the channel swap on pictures made on the GPU and would read it from the red.
    private static func material(_ shown: LowLevelTexture, opacity: LowLevelTexture) -> UnlitMaterial? {
        guard let colour = try? TextureResource(from: shown), let cover = try? TextureResource(from: opacity) else { return nil }
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: .white, texture: .init(colour))
        material.blending = .transparent(opacity: .init(scale: 1, texture: .init(cover)))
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

    @discardableResult
    func saveUndoPoint() -> Bool { isAvailable && simulation.saveUndoPoint() }

    @discardableResult
    func undo() -> Bool { isAvailable && simulation.undo() }

    func update(dt: Float) {
        guard let pictures else { return }
        simulation.update(dt: dt, into: { _ in pictures }, then: show)
    }

    // Paint over the camera picture is thinner and flatter (`PaintLook.overCamera`); on the canvas it has the canvas look.
    func setOverCamera(_ over: Bool) {
        guard over != simulation.overCamera else { return }
        simulation.setOverCamera(over)
        showing = .look(over ? .overCamera : .canvas)
    }

    // Runs a photo once the paint is shaded the canvas way and the GPU has caught up, even while the camera shows through the canvas, then puts the camera look back.
    func withStudioLook<T>(_ photo: () -> T) -> T {
        let shownBefore = showing
        if case .look = showing { showing = .look(.canvas) }
        if let pictures { simulation.shadeForPhoto(into: pictures, then: show) }
        let result = photo()
        if shownBefore != showing {
            showing = shownBefore
            simulation.redraw()
        }
        return result
    }

    private func show(_ commands: MTLCommandBuffer) {
        guard let pictures, let shown, let opacity, let sheenPipeline, let lookPipeline,
              let encoder = commands.makeComputeCommandEncoder() else { return }
        encoder.setTexture(pictures.albedo, index: 0)
        encoder.setTexture(pictures.normal, index: 1)
        switch showing {
        case .sheen(let amount):
            var sheen = amount
            encoder.setComputePipelineState(sheenPipeline)
            encoder.setTexture(shown.replace(using: commands), index: 2)
            encoder.setTexture(opacity.replace(using: commands), index: 3)
            encoder.setBytes(&sheen, length: MemoryLayout<Float>.stride, index: 0)
        case .look(let look):
            var place = SIMD4(center.x - size.x / 2, center.y + size.y / 2, size.x / Float(pictures.albedo.width), look.exposure)
            encoder.setComputePipelineState(lookPipeline)
            encoder.setTexture(pictures.roughness, index: 2)
            encoder.setTexture(pictures.glow, index: 3)
            encoder.setTexture(shown.replace(using: commands), index: 4)
            encoder.setTexture(opacity.replace(using: commands), index: 5)
            look.weights.withUnsafeBytes { encoder.setBytes($0.baseAddress!, length: $0.count, index: 0) }
            encoder.setBytes(&place, length: MemoryLayout<SIMD4<Float>>.stride, index: 1)
        }
        let width = pictures.albedo.width, height = pictures.albedo.height
        encoder.dispatchThreadgroups(MTLSize(width: (width + 15) / 16, height: (height + 15) / 16, depth: 1),
                                     threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
        encoder.endEncoding()
    }
}
