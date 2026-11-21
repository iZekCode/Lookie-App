//
//  CalibrationHatScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit
import simd
import UIKit

// The 3D layer with the beret, kept apart from the animals so the page can put it under the white hand dots while the animals stay in front of everything. An invisible head writes only depth, so the back of the beret (and its inner curve) disappears behind it, as if the hat sat on a head. One scene unit is one picture height.
@MainActor
final class CalibrationHatScene {
    let root = Entity()
    private let studio: CalibrationStudio

    private static let beretWidth: Float = 2.1
    private static let beretFit: Float = 0.75
    private static let hatAboveNose: Float = 0.26
    private static let headBelowHat: Float = 0.2
    private static let headRadii = SIMD3<Float>(0.32, 0.40, 0.30)
    private static let beretTilt: Float = -0.12

    private let hat = Entity()
    private let head = ModelEntity(mesh: .generateSphere(radius: 1), materials: [CalibrationHatScene.depthOnly()])
    private static let sortGroup = ModelSortGroup(depthPass: nil)
    private var hasBeret = false
    private var hatSpot: SIMD2<Float>?

    init() {
        studio = CalibrationStudio(in: root)
        hat.isEnabled = false
        root.addChild(hat)
        head.name = "headOccluder"
        head.components.set(ModelSortGroupComponent(group: Self.sortGroup, order: 0))
        head.isEnabled = false
        root.addChild(head)
        hangBeret()
    }

    private func hangBeret() {
        guard let beret = CalibrationModels.shared.beret() else { return }
        hasBeret = true
        hat.addChild(beret)
        studio.light(beret)
        var stack = [beret]
        while let next = stack.popLast() {
            stack.append(contentsOf: next.children)
            guard var model = next.components[ModelComponent.self] else { continue }
            model.materials = model.materials.map { material in
                guard var lit = material as? PhysicallyBasedMaterial else { return material }
                lit.blending = .transparent(opacity: .init(floatLiteral: 1))
                return lit
            }
            next.components.set(model)
            next.components.set(ModelSortGroupComponent(group: Self.sortGroup, order: 1))
        }
    }

    // A material that draws nothing but still hides what is behind it.
    private static func depthOnly() -> UnlitMaterial {
        var material = UnlitMaterial(color: .clear)
        material.blending = .transparent(opacity: .init(floatLiteral: 0))
        material.writesDepth = true
        return material
    }

    // `head` (the nose) and `shoulderWidth` are in picture terms (0 to 1, y down).
    func update(dt: Float, aspect: Float, step: CalibrationStep, head nose: SIMD2<Float>?, shoulderWidth: Float) {
        if !hasBeret { hangBeret() }
        guard step.showsHat, let nose else {
            hat.isEnabled = false
            head.isEnabled = false
            hatSpot = nil
            return
        }
        let width = shoulderWidth * aspect
        let target = CalibrationSpace.scenePoint(nose, aspect: aspect) + SIMD2(0, Self.hatAboveNose * width)
        let spot = hatSpot ?? target
        let next = spot + (target - spot) * min(1, dt * 12)
        hatSpot = next
        hat.position = SIMD3(next.x, next.y, 0)
        hat.scale = SIMD3(repeating: Self.beretFit * width / Self.beretWidth)
        hat.orientation = simd_quatf(angle: Self.beretTilt, axis: SIMD3(1, 0, 0))
        hat.isEnabled = true
        head.position = SIMD3(next.x, next.y - Self.headBelowHat * width, 0)
        head.scale = Self.headRadii * width
        head.isEnabled = true
    }
}
