//
//  CalibrationBucket.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import RealityKit
import UIKit
import simd

// One paint bucket in the calibration scene: the glass, the liquid that rises in it, and the oil paint on the liquid that the animals' colours are stirred into.
@MainActor
final class CalibrationBucket {
    static let scale: Float = 0.195
    static let rimHeight: Float = 0.9 * scale * 0.94
    static let halfWidth: Float = 0.63 * scale
    static let footDrop: Float = 0.435 * 0.35 * scale
    private static let liquidBase: Float = 0.03
    private static let liquidTop: Float = 0.85
    private static let paintResolution = 512
    private static let stirRadius: Float = 0.12
    private static let stirTurnsPerSecond: Float = 0.45
    private static let segments = 48
    private static let sortGroup = ModelSortGroup(depthPass: nil)

    let entity = Entity()
    private let liquid = ModelEntity()
    private var liquidShape: SIMD2<Float> = .zero
    private var liquidColor: SIMD3<Float>?
    private var liquidMaterial: any Material = CalibrationBucket.balloon(.zero)
    private var paint: RealityPaintLayer?
    private var stirClock: Float = 0
    private var stirPoints: [SIMD2<Float>?] = []
    private var hasStirred = false
    private var hasModel = false

    init() {
        liquid.name = "liquid"
        liquid.isEnabled = false
        liquid.components.set(ModelSortGroupComponent(group: Self.sortGroup, order: 1))
        entity.addChild(liquid)
        entity.scale = SIMD3(repeating: Self.scale)
        entity.orientation = simd_quatf(angle: 0.35, axis: SIMD3(1, 0, 0))
        entity.isEnabled = false
        hangModel()
    }

    // The bucket's own glass drawn as a pale see-through skin that hides nothing behind it.
    private func hangModel() {
        guard let bucket = CalibrationModels.shared.bucket() else { return }
        hasModel = true
        var stack = [bucket]
        while let next = stack.popLast() {
            stack.append(contentsOf: next.children)
            guard var model = next.components[ModelComponent.self] else { continue }
            model.materials = model.materials.map { material in
                guard material.name?.contains("Glass") == true else { return material }
                var glass = UnlitMaterial(color: UIColor(white: 0.92, alpha: 1))
                glass.blending = .transparent(opacity: .init(floatLiteral: 0.5))
                glass.writesDepth = false
                return glass
            }
            next.components.set(model)
            next.components.set(ModelSortGroupComponent(group: Self.sortGroup, order: 0))
        }
        entity.addChild(bucket)
    }

    var needsLight = true

    static func mouth(base: SIMD2<Float>) -> SIMD2<Float> { base - SIMD2(0, rimHeight) }

    static func surface(base: SIMD2<Float>, level: Float) -> SIMD2<Float> {
        SIMD2(base.x, base.y - (liquidBase + level * liquidTop) * scale * 0.94)
    }

    // Puts the bucket on the picture and sets how high its liquid stands, in the colour of what was poured.
    func place(step: CalibrationStep, fill: PaintBucketFill, base uv: SIMD2<Float>, aspect: Float) {
        if !hasModel {
            hangModel()
            needsLight = needsLight || hasModel
        }
        entity.isEnabled = step.showsBucket
        let base = CalibrationSpace.scenePoint(uv, aspect: aspect)
        entity.position = SIMD3(base.x, base.y, 0.2)
        let height = fill.level * Self.liquidTop
        liquid.isEnabled = fill.level > 0.001
        guard liquid.isEnabled else { return }
        let rim = 0.40 + (0.57 - 0.40) * (height / 0.9)
        shapeLiquid(height: height, top: rim)
        liquid.position = SIMD3(0, Self.liquidBase + height / 2, 0)
        if paint == nil, fill.color != liquidColor {
            liquidColor = fill.color
            setLiquidMaterial(Self.balloon(fill.color))
        }
    }

    func keepPaint(while step: CalibrationStep) {
        if !step.showsBucket {
            if paint != nil { releasePaint() }
        } else if paint == nil && step == .filling {
            preparePaint()
        }
    }

    func update(dt: Float) {
        stirClock += dt
        paint?.update(dt: dt)
    }

    // While an animal pours, the bucket's paint swirls in that animal's colour.
    func stir(animal index: Int, count: Int, pouring: Bool, fill: PaintBucketFill) {
        guard let paint else { return }
        if stirPoints.count != count { stirPoints = Array(repeating: nil, count: count) }
        if fill.level <= 0.001 && hasStirred {
            paint.clear()
            hasStirred = false
        }
        guard pouring else {
            stirPoints[index] = nil
            return
        }
        let color = fill.pigment
        paint.recolor(at: .zero, radius: 0.9, color: color)
        if !hasStirred {
            var coat = BrushStyle.oil
            coat.amount = 1
            coat.bristles = 0
            paint.stamp(from: .zero, to: .zero, radius: 0.9, color: color, speed: 0.3, seed: 1, style: coat)
            hasStirred = true
        }
        let turn = stirClock * Self.stirTurnsPerSecond * 2 * .pi + Float(index) * .pi
        let reach = 0.05 + 0.62 * (0.5 + 0.5 * sin(stirClock * 1.3 + Float(index) * 2.1))
        let point = SIMD2(cos(turn), sin(turn)) * reach
        let from = stirPoints[index] ?? point
        paint.stamp(from: from, to: point, radius: Self.stirRadius, color: color, speed: 0.5,
                    seed: stirClock * 3.1 + Float(index) * 7.7, style: .oil, drag: point - from)
        stirPoints[index] = point
    }

    private func preparePaint() {
        let layer = RealityPaintLayer(center: .zero, size: SIMD2(1, 1), z: 0, pixelsAcross: Self.paintResolution)
        guard let surface = layer.material else { return }
        paint = layer
        setLiquidMaterial(surface)
    }

    private func releasePaint() {
        paint = nil
        stirPoints = []
        hasStirred = false
        liquidColor = nil
    }

    // The liquid keeps its material even before it has a shape (the paint is ready before the first drop falls in).
    private func setLiquidMaterial(_ material: any Material) {
        liquidMaterial = material
        guard var model = liquid.model else { return }
        model.materials = [material]
        liquid.model = model
    }

    // The glossy coloured liquid before any paint is stirred in.
    private static func balloon(_ color: SIMD3<Float>) -> PhysicallyBasedMaterial {
        let shown = Paint.platform(color)
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: shown)
        material.emissiveColor = .init(color: shown)
        material.emissiveIntensity = 0.5 * CalibrationStudio.exposure
        material.roughness = .init(floatLiteral: 0.28)
        material.metallic = .init(floatLiteral: 0)
        material.clearcoat = .init(floatLiteral: 1)
        material.clearcoatRoughness = .init(floatLiteral: 0.08)
        return material
    }

    // The liquid is a cone cut flat at both ends, `height` tall, 0.4 wide at the bottom and `top` wide at the top, with its middle at the origin; it is rebuilt only when its size changes.
    private func shapeLiquid(height: Float, top: Float) {
        let shape = SIMD2(height, top)
        guard simd_distance(shape, liquidShape) > 0.0005 || liquid.model == nil,
              let mesh = try? MeshResource.generate(from: [Self.frustum(height: height, bottom: 0.4, top: top)]) else { return }
        liquidShape = shape
        if liquid.model == nil { needsLight = true }
        liquid.model = ModelComponent(mesh: mesh, materials: [liquidMaterial])
    }

    private static func frustum(height: Float, bottom: Float, top: Float) -> MeshDescriptor {
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], uvs: [SIMD2<Float>] = [], indices: [UInt32] = []
        let n = segments
        let half = height / 2
        let slope = (bottom - top) / max(height, 0.0001)
        for i in 0...n {
            let a = Float(i) / Float(n) * 2 * .pi
            let dir = SIMD3(sin(a), 0, cos(a))
            let normal = simd_normalize(SIMD3(dir.x, slope, dir.z))
            positions += [dir * top + SIMD3(0, half, 0), dir * bottom - SIMD3(0, half, 0)]
            normals += [normal, normal]
            uvs += [SIMD2(Float(i) / Float(n), 1), SIMD2(Float(i) / Float(n), 0)]
        }
        for i in 0..<n {
            let t0 = UInt32(i * 2), b0 = t0 + 1, t1 = t0 + 2, b1 = t0 + 3
            indices += [t0, b0, t1, t1, b0, b1]
        }
        for (y, r, up) in [(half, top, Float(1)), (-half, bottom, Float(-1))] {
            let centre = UInt32(positions.count)
            positions.append(SIMD3(0, y, 0))
            normals.append(SIMD3(0, up, 0))
            uvs.append(SIMD2(0.5, 0.5))
            for i in 0...n {
                let a = Float(i) / Float(n) * 2 * .pi
                positions.append(SIMD3(sin(a) * r, y, cos(a) * r))
                normals.append(SIMD3(0, up, 0))
                uvs.append(SIMD2(0.5 + sin(a) * 0.5, 0.5 - cos(a) * 0.5 * up))
            }
            for i in 0..<UInt32(n) {
                indices += up > 0 ? [centre, centre + 1 + i, centre + 2 + i] : [centre, centre + 2 + i, centre + 1 + i]
            }
        }
        var descriptor = MeshDescriptor(name: "liquid")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.textureCoordinates = MeshBuffers.TextureCoordinates(uvs)
        descriptor.primitives = .triangles(indices)
        return descriptor
    }
}
