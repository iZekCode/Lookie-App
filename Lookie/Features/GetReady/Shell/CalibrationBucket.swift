//
//  CalibrationBucket.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SceneKit
import UIKit
import simd

// One paint bucket in the calibration scene: the glass, the liquid that rises in it, and the oil paint on the liquid that the animals' colours are stirred into.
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

    let node = SCNNode()
    private let liquidNode = SCNNode()
    private let liquid = SCNCone(topRadius: 0.4, bottomRadius: 0.4, height: 0.01)
    private let liquidMaterial = Toybox.balloon(.zero, wobble: 0.004, speed: 4)
    private var paint: PaintLayer?
    private var stirClock: Float = 0
    private var stirPoints: [SIMD2<Float>?] = []
    private var hasStirred = false

    init() {
        if let bucket = CalibrationModels.shared.bucket() {
            bucket.enumerateHierarchy { node, _ in
                for material in node.geometry?.materials ?? [] where material.name?.contains("Glass") == true {
                    material.lightingModel = .constant
                    material.diffuse.contents = UIColor(white: 0.92, alpha: 0.5)
                    material.transparency = 1
                    material.transparencyMode = .aOne
                    material.writesToDepthBuffer = false
                }
            }
            node.addChildNode(bucket)
        }
        liquid.firstMaterial = liquidMaterial
        liquid.radialSegmentCount = 48
        liquidNode.geometry = liquid
        liquidNode.renderingOrder = 10
        liquidNode.isHidden = true
        node.addChildNode(liquidNode)
        node.simdScale = SIMD3(repeating: Self.scale)
        node.eulerAngles = SCNVector3(0.35, 0, 0)
        node.isHidden = true
    }

    static func mouth(base: SIMD2<Float>) -> SIMD2<Float> { base - SIMD2(0, rimHeight) }

    static func surface(base: SIMD2<Float>, level: Float) -> SIMD2<Float> {
        SIMD2(base.x, base.y - (liquidBase + level * liquidTop) * scale * 0.94)
    }

    // Puts the bucket on the picture and sets how high its liquid stands, in the colour of what was poured.
    func place(step: CalibrationStep, fill: PaintBucketFill, base uv: SIMD2<Float>, aspect: Float) {
        node.isHidden = !step.showsBucket
        let base = CalibrationSpace.scenePoint(uv, aspect: aspect)
        node.simdPosition = SIMD3(base.x, base.y, 0.2)
        let height = fill.level * Self.liquidTop
        liquidNode.isHidden = fill.level <= 0.001
        guard !liquidNode.isHidden else { return }
        let rim = 0.40 + (0.57 - 0.40) * (height / 0.9)
        liquid.height = CGFloat(height)
        liquid.bottomRadius = 0.40
        liquid.topRadius = CGFloat(rim)
        liquidNode.simdPosition = SIMD3(0, Self.liquidBase + height / 2, 0)
        liquidMaterial.diffuse.contents = Paint.platform(fill.color)
        liquidMaterial.emission.contents = Paint.platform(fill.color)
        liquidMaterial.emission.intensity = 0.5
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
        let layer = PaintLayer(center: .zero, size: SIMD2(1, 1), z: 0, pixelsAcross: Self.paintResolution)
        guard layer.isAvailable, let surface = layer.surfaceMaterial else { return }
        surface.shaderModifiers = [.geometry: Toybox.wobbleShader]
        Toybox.setWobble(surface, 0.004)
        surface.setValue(NSNumber(value: 4), forKey: "wobbleSpeed")
        liquid.materials = [surface, surface, surface]
        paint = layer
    }

    private func releasePaint() {
        paint = nil
        stirPoints = []
        hasStirred = false
        liquid.materials = [liquidMaterial]
    }
}
