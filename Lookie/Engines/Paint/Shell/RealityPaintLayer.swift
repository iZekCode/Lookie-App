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

// Wet oil paint shown with RealityKit: the shared `PaintSimulation` shades it, `paintLook` lights it the way the SceneKit canvas did (`PaintLook`), and a plane shows that picture as it is, with no light or tone change of RealityKit's own. Every layer, whatever its size, looks like the canvas pixel for pixel: the fabric weave inside the paint and the canvas light are laid out per pixel as on the canvas.
@MainActor
final class RealityPaintLayer {
    let entity = ModelEntity()
    let simulation: PaintSimulation
    var look: PaintLook {
        didSet { if look != oldValue { simulation.redraw() } }
    }
    private let z: Float
    private var place = SIMD4<Float>.zero
    private var pictures: PaintPictures?
    private var shown: LowLevelTexture?
    private var opacity: LowLevelTexture?
    private var lookPipeline: MTLComputePipelineState?
    private(set) var material: UnlitMaterial?

    var isAvailable: Bool { material != nil }
    var undoCount: Int { simulation.undoCount }
    var revision: Int { simulation.revision }
    var makesMap: Bool {
        get { simulation.makesMap }
        set { simulation.makesMap = newValue }
    }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintSimulation.defaultResolution,
         look: PaintLook = .canvas) {
        let canvasPixel = CanvasLayout.canvasSize.x / Float(PaintSimulation.defaultResolution)
        let pixel = size.x / Float(pixelsAcross)
        simulation = PaintSimulation(center: center, size: size, pixelsAcross: pixelsAcross,
                                     weaveThreadPitch: PaintSimulation.defaultWeaveThreadPitch * pixel / canvasPixel)
        self.look = look
        self.z = z
        entity.position = SIMD3(center.x, center.y, z)
        guard simulation.isAvailable,
              let albedo = simulation.makeTexture(.rgba8Unorm), let glow = simulation.makeTexture(.rgba8Unorm),
              let normal = simulation.makeTexture(.rgba8Unorm), let roughness = simulation.makeTexture(.rgba8Unorm),
              let device = simulation.device, let library = device.makeDefaultLibrary(),
              let pipeline = library.makeFunction(name: "paintLook").flatMap({ try? device.makeComputePipelineState(function: $0) }),
              let shown = Self.picture(.rgba16Float, like: simulation), let opacity = Self.picture(.r16Float, like: simulation),
              let material = Self.material(shown, opacity: opacity) else { return }
        pictures = PaintPictures(albedo: albedo, glow: glow, normal: normal, roughness: roughness)
        self.shown = shown
        self.opacity = opacity
        lookPipeline = pipeline
        let height = Float(simulation.height), lookPixel = CanvasLayout.canvasSize.y / height
        place = SIMD4(CanvasLayout.canvasCenter.x - Float(simulation.width) * lookPixel / 2,
                      CanvasLayout.canvasCenter.y + CanvasLayout.canvasSize.y / 2, lookPixel, 0)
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

    // See `PaintSimulation.wipe`.
    func wipe(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, dt: Float) {
        simulation.wipe(from: a, to: b, radius: radius, dt: dt)
    }

    var paintMap: PaintMap? {
        simulation.paintMap
    }

    func recolor(at center: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>) {
        simulation.recolor(at: center, radius: radius, color: paint)
    }

    func clear() { simulation.clear() }

    @discardableResult
    func saveUndoPoint() -> Bool { isAvailable && simulation.saveUndoPoint() }

    @discardableResult
    func undo() -> Bool { isAvailable && simulation.undo() }

    // See `PaintSimulation.copyPaint`.
    func copyPaint(_ done: @escaping @Sendable (PaintCopy?) -> Void) -> Bool { isAvailable && simulation.copyPaint(done) }

    func resume(_ copy: PaintCopy) -> Bool { isAvailable && simulation.resume(copy) }

    func update(dt: Float) {
        guard let pictures else { return }
        simulation.update(dt: dt, into: { _ in pictures }, then: show)
        redraw()
    }

    // Asks the 3D view to draw again. It only draws when something in the scene changes, and a new paint picture does not count, so a view that first drew while still fading in stayed empty and fresh strokes did not show; the paint is moved a hair (too little to see) on every frame.
    private func redraw() {
        entity.position.z = entity.position.z == z ? z + Self.redrawNudge : z
    }

    private static let redrawNudge: Float = 0.00001

    // Paint over the camera picture keeps the canvas colours and texture; only the paint's shadow on the bare canvas is left out, since there is no canvas to fall on.
    func setOverCamera(_ over: Bool) {
        simulation.setOverCamera(over)
    }

    // Runs a photo once the paint is shaded the canvas way and the GPU has caught up, even while the camera shows through the canvas.
    func withStudioLook<T>(_ photo: () -> T) -> T {
        if let pictures { simulation.shadeForPhoto(into: pictures, then: show) }
        return photo()
    }

    // Lights the shaded paint the canvas way into the picture the plane shows, on the same GPU commands.
    private func show(_ commands: MTLCommandBuffer) {
        guard let pictures, let shown, let opacity, let lookPipeline,
              let encoder = commands.makeComputeCommandEncoder() else { return }
        var place = SIMD4(self.place.x, self.place.y, self.place.z, look.exposure)
        encoder.setComputePipelineState(lookPipeline)
        encoder.setTexture(pictures.albedo, index: 0)
        encoder.setTexture(pictures.normal, index: 1)
        encoder.setTexture(pictures.roughness, index: 2)
        encoder.setTexture(pictures.glow, index: 3)
        encoder.setTexture(shown.replace(using: commands), index: 4)
        encoder.setTexture(opacity.replace(using: commands), index: 5)
        look.weights.withUnsafeBytes { encoder.setBytes($0.baseAddress!, length: $0.count, index: 0) }
        encoder.setBytes(&place, length: MemoryLayout<SIMD4<Float>>.stride, index: 1)
        let width = pictures.albedo.width, height = pictures.albedo.height
        encoder.dispatchThreadgroups(MTLSize(width: (width + 15) / 16, height: (height + 15) / 16, depth: 1),
                                     threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
        encoder.endEncoding()
    }
}
