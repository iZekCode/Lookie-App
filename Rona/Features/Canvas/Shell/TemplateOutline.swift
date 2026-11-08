//
//  TemplateOutline.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The dotted picture lying on the canvas just under the paint, for the child to trace. It never goes into the saved image.
final class TemplateOutline {
    let node = SCNNode()
    private let material = SCNMaterial()
    private let origin: SIMD2<Float>
    private let size: SIMD2<Float>
    private let marks: [[SIMD2<Float>]]

    private static let pixelsPerUnit: Float = 200
    private static let lineWidth: Float = 0.06
    private static let eyeRadius: Float = 0.07
    private static let ink = CGColor(red: 0.42, green: 0.36, blue: 0.3, alpha: 0.5)

    init(art: OutlineArt, canvasCenter: SIMD2<Float>, canvasSize: SIMD2<Float>, z: Float) {
        origin = canvasCenter - canvasSize * 0.5
        size = canvasSize
        let shape = art.shape(center: canvasCenter + SIMD2(0, 0.15), size: canvasSize * SIMD2(0.72, 0.68) * art.spread)
        marks = shape.lines.flatMap { OutlineDashes.cut($0) } + shape.eyes.map { [$0] }

        let plane = SCNPlane(width: CGFloat(canvasSize.x), height: CGFloat(canvasSize.y))
        material.lightingModel = .physicallyBased
        material.roughness.contents = NSNumber(value: 1.0)
        material.metalness.contents = NSNumber(value: 0.0)
        material.transparencyMode = .aOne
        material.writesToDepthBuffer = false
        plane.materials = [material]
        node.geometry = plane
        node.castsShadow = false
        node.simdPosition = SIMD3(canvasCenter.x, canvasCenter.y, z)
        node.opacity = 0
        node.runAction(.fadeIn(duration: 0.4))
        render()
    }

    // Shows or hides the dashes (the guide switch in the settings menu).
    func setVisible(_ visible: Bool) {
        node.runAction(.fadeOpacity(to: visible ? 1 : 0, duration: 0.25))
    }

    func fadeAway() {
        node.runAction(.sequence([.fadeOut(duration: 0.35), .removeFromParentNode()]))
    }

    private func render() {
        let s = Self.pixelsPerUnit
        let image = Toybox.image(width: Int(size.x * s), height: Int(size.y * s)) { ctx in
            func px(_ p: SIMD2<Float>) -> CGPoint {
                CGPoint(x: CGFloat((p.x - origin.x) * s), y: CGFloat((p.y - origin.y) * s))
            }
            ctx.setStrokeColor(Self.ink)
            ctx.setFillColor(Self.ink)
            ctx.setLineWidth(CGFloat(Self.lineWidth * s))
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            for mark in marks {
                if mark.count == 1 {
                    let c = px(mark[0])
                    let r = CGFloat(Self.eyeRadius * s)
                    ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                } else {
                    ctx.move(to: px(mark[0]))
                    for p in mark.dropFirst() { ctx.addLine(to: px(p)) }
                    ctx.strokePath()
                }
            }
        }
        material.diffuse.contents = Toybox.platformImage(image)
    }
}
