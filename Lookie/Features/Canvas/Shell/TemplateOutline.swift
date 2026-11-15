//
//  TemplateOutline.swift
//  Lookie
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
    private let progress: OutlineProgress?
    private var shownDone: [Bool]
    private var lastRender: Double = 0
    // The whole lines (before they are cut into dashes) in canvas units, the same ones the voice guide follows.
    let lines: [[SIMD2<Float>]]

    private static let pixelsPerUnit: Float = 200
    private static let lineWidth: Float = 0.06
    private static let eyeRadius: Float = 0.07
    private static let ink = CGColor(red: 0.42, green: 0.36, blue: 0.3, alpha: 0.5)
    private static let inkDone = CGColor(red: 0.2, green: 0.62, blue: 0.36, alpha: 0.9)

    init(art: OutlineArt, canvasCenter: SIMD2<Float>, canvasSize: SIMD2<Float>, z: Float) {
        origin = canvasCenter - canvasSize * 0.5
        size = canvasSize
        let shape = art.shape(center: canvasCenter + SIMD2(0, 0.15), size: canvasSize * SIMD2(0.72, 0.68) * art.spread)
        lines = shape.lines
        let dashes = shape.lines.flatMap { OutlineDashes.cut($0) }
        marks = dashes + shape.eyes.map { [$0] }
        progress = GuideRoute(lines: shape.lines).map { OutlineProgress(dashes: dashes, route: $0) }
        shownDone = Array(repeating: false, count: marks.count)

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

    // Lights up the dashes the paint has covered, or all of them once the picture is finished; redraws at most a few times a second.
    func showProgress(covered: [Bool], finished: Bool) {
        guard let progress else { return }
        var done = progress.done(covered: covered)
        if finished { done = done.indices.map { _ in true } }
        done += Array(repeating: false, count: marks.count - done.count)
        guard done != shownDone else { return }
        let now = CACurrentMediaTime()
        guard now - lastRender >= 0.2 else { return }
        lastRender = now
        shownDone = done
        render()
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
            for (index, mark) in marks.enumerated() {
                let done = shownDone[index]
                ctx.setStrokeColor(done ? Self.inkDone : Self.ink)
                ctx.setFillColor(done ? Self.inkDone : Self.ink)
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
