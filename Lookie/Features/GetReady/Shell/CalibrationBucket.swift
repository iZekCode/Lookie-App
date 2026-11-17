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
    // About as tall as the body figure was (a bit under a third of the picture, handle included).
    static let scale: Float = 0.195
    static let rimHeight: Float = 0.9 * scale * 0.94
    // How far the bucket reaches from its base on a side and below it, in picture heights; the page uses these to keep it off the screen edge.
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
    // The paint in the bucket: a small canvas of the same oil paint, which a pouring animal stirs its colour into.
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
        // Drawn after the milky glass so the paint inside keeps its own colour.
        liquidNode.renderingOrder = 10
        liquidNode.isHidden = true
        node.addChildNode(liquidNode)
        node.simdScale = SIMD3(repeating: Self.scale)
        node.eulerAngles = SCNVector3(0.35, 0, 0)
        node.isHidden = true
    }

    // Where the paint stream comes in (the rim) and where it lands (the liquid's top), in picture terms (0 to 1, y down).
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

    // The bucket's paint lives as long as the bucket shows (through the countdown too), apart from the streams' paint layer.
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

    // While an animal pours here, the bucket's paint is stirred in a slow swirl with the colour of the animal that poured
    // (`PaintBucketFill.pigment`), so the bucket holds one colour with the same oil texture as the stream.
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
        // The whole surface takes the newest colour every frame, keeping its texture, so the bucket is always one colour.
        paint.recolor(at: .zero, radius: 0.9, color: color)
        // The first paint in covers the whole surface, so no bare canvas ever shows.
        if !hasStirred {
            var coat = BrushStyle.oil
            coat.amount = 1
            coat.bristles = 0
            paint.stamp(from: .zero, to: .zero, radius: 0.9, color: color, speed: 0.3, seed: 1, style: coat)
            hasStirred = true
        }
        let turn = stirClock * Self.stirTurnsPerSecond * 2 * .pi + Float(index) * .pi
        // The swirl reaches from the middle out to the rim and back, so within a few turns every part takes the newest colour.
        let reach = 0.05 + 0.62 * (0.5 + 0.5 * sin(stirClock * 1.3 + Float(index) * 2.1))
        let point = SIMD2(cos(turn), sin(turn)) * reach
        let from = stirPoints[index] ?? point
        paint.stamp(from: from, to: point, radius: Self.stirRadius, color: color, speed: 0.5,
                    seed: stirClock * 3.1 + Float(index) * 7.7, style: .oil, drag: point - from)
        stirPoints[index] = point
    }

    // The bucket's paint is laid on a small square canvas of oil paint, and its lit surface covers the liquid (top and sides).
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
