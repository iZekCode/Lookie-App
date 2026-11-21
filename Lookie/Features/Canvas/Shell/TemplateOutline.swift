//
//  TemplateOutline.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import QuartzCore
import RealityKit
import UIKit
import simd

// The dotted picture lying on the canvas just under the paint, for the child to trace. It never goes into the saved image. It shows its picture as it is: on the SceneKit canvas the studio light and the camera's exposure cancelled out on it (within 2 percent).
@MainActor
final class TemplateOutline {
    let entity = ModelEntity()
    private var texture: TextureResource?
    private var fade: Float = 0
    private let origin: SIMD2<Float>
    private let size: SIMD2<Float>
    private let marks: [[SIMD2<Float>]]
    private let progress: OutlineProgress?
    private var shownDone: [Bool]
    private var lastRender: Double = 0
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

        entity.position = SIMD3(canvasCenter.x, canvasCenter.y, z)
        entity.components.set(OpacityComponent(opacity: 0))
        guard let picture = picture(), let texture = try? TextureResource(image: picture, options: .init(semantic: .color)) else { return }
        self.texture = texture
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: .white, texture: .init(texture))
        var alpha = MaterialParameters.Texture(texture)
        alpha.swizzle = MTLTextureSwizzleChannels(red: .alpha, green: .alpha, blue: .alpha, alpha: .alpha)
        material.blending = .transparent(opacity: .init(scale: 1, texture: alpha))
        material.writesDepth = false
        entity.model = ModelComponent(mesh: .generatePlane(width: canvasSize.x, height: canvasSize.y), materials: [material])
    }

    // Fades the picture in over its first 0.4 seconds.
    func update(dt: Float) {
        guard fade < 1 else { return }
        fade = min(fade + dt / 0.4, 1)
        entity.components.set(OpacityComponent(opacity: fade))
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
        if let picture = picture() { try? texture?.replace(withImage: picture, options: .init(semantic: .color)) }
    }

    private func picture() -> CGImage? {
        let s = Self.pixelsPerUnit
        return Toybox.image(width: Int(size.x * s), height: Int(size.y * s)) { ctx in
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
    }
}
