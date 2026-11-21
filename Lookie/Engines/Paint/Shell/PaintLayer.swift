//
//  PaintLayer.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import SceneKit
import Metal
import simd

// Wet oil paint on the canvas, shown in SceneKit: a plane whose lit material reads the pictures the shared `PaintSimulation` shades every step.
final class PaintLayer {
    let node = SCNNode()

    static let emission: CGFloat = 0.45
    private static let dryClearCoat: Float = 0.04

    let simulation: PaintSimulation
    private let surface: SCNNode
    private var material: SCNMaterial?
    private var pictures: PaintPictures?
    var surfaceMaterial: SCNMaterial? { material }
    var emission: CGFloat = PaintLayer.emission {
        didSet { material?.emission.intensity = emission }
    }
    var isAvailable: Bool { pictures != nil }
    var undoCount: Int { simulation.undoCount }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintSimulation.defaultResolution,
         weaveThreadPitch: Float = PaintSimulation.defaultWeaveThreadPitch) {
        simulation = PaintSimulation(center: center, size: size, pixelsAcross: pixelsAcross, weaveThreadPitch: weaveThreadPitch)

        let plane = SCNPlane(width: CGFloat(size.x), height: CGFloat(size.y))
        surface = SCNNode(geometry: plane)
        surface.simdPosition = SIMD3(center.x, center.y, z)
        surface.castsShadow = false
        node.addChildNode(surface)

        guard simulation.isAvailable,
              let albedo = simulation.makeTexture(.rgba8Unorm), let glow = simulation.makeTexture(.rgba8Unorm),
              let normal = simulation.makeTexture(.rgba8Unorm), let roughness = simulation.makeTexture(.rgba8Unorm) else {
            surface.isHidden = true
            return
        }
        pictures = PaintPictures(albedo: albedo, glow: glow, normal: normal, roughness: roughness)

        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = albedo
        m.emission.contents = glow
        m.emission.intensity = Self.emission
        m.normal.contents = normal
        m.roughness.contents = roughness
        m.metalness.contents = NSNumber(value: 0.0)
        m.clearCoat.contents = NSNumber(value: Self.dryClearCoat)
        m.clearCoatRoughness.contents = NSNumber(value: 0.45)
        m.transparencyMode = .aOne
        m.blendMode = .alpha
        m.writesToDepthBuffer = false
        plane.materials = [m]
        material = m
    }

    static let defaultResolution = PaintSimulation.defaultResolution
    static let defaultWeaveThreadPitch = PaintSimulation.defaultWeaveThreadPitch

    // Over the camera picture the paint is thinner and flat, with less glow and no varnish.
    func setOverCamera(_ over: Bool) {
        guard over != simulation.overCamera else { return }
        simulation.setOverCamera(over)
        emission = over ? 0.12 : Self.emission
        material?.clearCoat.contents = NSNumber(value: over ? 0 : Self.dryClearCoat)
    }

    // Runs a photo once the GPU has caught up, with the paint shaded the normal way even while the camera shows through the canvas and thins it out.
    func withStudioLook<T>(_ photo: () -> T) -> T {
        let overCamera = simulation.overCamera
        material?.emission.intensity = Self.emission
        material?.clearCoat.contents = NSNumber(value: Self.dryClearCoat)
        if let pictures { simulation.shadeForPhoto(into: pictures) }
        defer {
            material?.emission.intensity = emission
            material?.clearCoat.contents = NSNumber(value: overCamera ? 0 : Self.dryClearCoat)
        }
        return photo()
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
        let pictures = pictures
        simulation.update(dt: dt) { _ in pictures }
    }
}
