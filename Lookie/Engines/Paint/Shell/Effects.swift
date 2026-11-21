//
//  Effects.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import CoreGraphics
import RealityKit
import UIKit
import simd

// Short-lived flying things on the canvas: the splash of paint drops, sparkles and dots when a buddy picks up a new colour.
@MainActor
final class Effects {
    private struct Drop {
        let entity: ModelEntity
        var velocity: SIMD3<Float>
        var age: Float = 0
        let life: Float
        let gravity: Float
    }

    private struct Burst {
        let entity: Entity
        var age: Float = 0
    }

    let root = Entity()
    private var drops: [Drop] = []
    private var bursts: [Burst] = []
    private let light: (Entity) -> Void
    private static let starImage = Toybox.image(width: 64, height: 64, draw: drawStar).flatMap(texture)
    private static let dotImage = Toybox.dot().flatMap { $0.cgImage }.flatMap(texture)

    // `light` lets the scene light the drops.
    init(light: @escaping (Entity) -> Void = { _ in }) {
        self.light = light
    }

    var flyingCount: Int { drops.count }

    // Paint drops fly up out of the character, with white sparkles and a puff of dots in its colour.
    func colorSplash(at point: SIMD3<Float>, color: SIMD3<Float>) {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: Paint.platform(color))
        material.roughness = .init(floatLiteral: 0.2)
        material.metallic = .init(floatLiteral: 0)
        material.clearcoat = .init(floatLiteral: 1)
        material.clearcoatRoughness = .init(floatLiteral: 0.08)
        for _ in 0..<8 {
            let drop = ModelEntity(mesh: .generateSphere(radius: Float.random(in: 0.025...0.045)), materials: [material])
            drop.position = point
            drop.components.set(OpacityComponent(opacity: 1))
            root.addChild(drop)
            light(drop)
            let v = SIMD3<Float>(Float.random(in: -1.4...1.4), Float.random(in: 1.5...3.2), Float.random(in: 0...1))
            drops.append(Drop(entity: drop, velocity: v, life: 0.8, gravity: -8))
        }
        emit(at: point, image: Self.starImage, color: SIMD3(1, 1, 1), count: 18, speed: 1.4, size: 0.09, life: 0.6,
             additive: true, gravity: 0, damping: 2, spin: true)
        emit(at: point, image: Self.dotImage, color: color, count: 24, speed: 1.8, size: 0.05, life: 0.9,
             additive: false, gravity: -2, damping: 1.2, spin: false)
    }

    // MARK: Per frame

    func update(dt: Float) {
        for i in drops.indices {
            drops[i].age += dt
            drops[i].velocity.y += drops[i].gravity * dt
            drops[i].velocity *= exp(-dt * 0.6)
            let d = drops[i]
            d.entity.position += d.velocity * dt
            let t = min(d.age / d.life, 1)
            d.entity.components.set(OpacityComponent(opacity: t < 0.65 ? 1 : 1 - (t - 0.65) / 0.35))
        }
        for d in drops where d.age >= d.life { d.entity.removeFromParent() }
        drops.removeAll { $0.age >= $0.life }
        for i in bursts.indices { bursts[i].age += dt }
        for b in bursts where b.age >= 2 { b.entity.removeFromParent() }
        bursts.removeAll { $0.age >= 2 }
    }

    // MARK: Particles

    private func emit(at position: SIMD3<Float>, image: TextureResource?, color: SIMD3<Float>, count: Float, speed: Float,
                      size: Float, life: Float, additive: Bool, gravity: Float, damping: Float, spin: Bool) {
        var particles = ParticleEmitterComponent()
        particles.emitterShape = .point
        particles.birthDirection = .world
        particles.emissionDirection = SIMD3(0, 1, 0)
        particles.speed = speed
        particles.speedVariation = speed * 0.6
        particles.timing = .once(warmUp: nil, emit: .init(duration: 0.06))
        particles.mainEmitter.birthRate = count / 0.06
        particles.mainEmitter.spreadingAngle = .pi
        particles.mainEmitter.lifeSpan = Double(life)
        particles.mainEmitter.lifeSpanVariation = Double(life * 0.4)
        particles.mainEmitter.size = size
        particles.mainEmitter.sizeVariation = size * 0.6
        particles.mainEmitter.color = .constant(.single(Paint.platform(color)))
        particles.mainEmitter.image = image
        particles.mainEmitter.blendMode = additive ? .additive : .alpha
        particles.mainEmitter.acceleration = SIMD3(0, gravity, 0)
        particles.mainEmitter.dampingFactor = damping
        particles.mainEmitter.opacityCurve = .quickFadeInOut
        particles.mainEmitter.isLightingEnabled = false
        if spin {
            particles.mainEmitter.angularSpeed = 7
            particles.mainEmitter.angularSpeedVariation = 5
        }
        let emitter = Entity()
        emitter.position = position
        emitter.components.set(particles)
        root.addChild(emitter)
        bursts.append(Burst(entity: emitter))
    }

    // MARK: Images

    private static func texture(_ image: CGImage) -> TextureResource? {
        try? TextureResource(image: image, options: .init(semantic: .color))
    }

    private static func drawStar(_ ctx: CGContext) {
        let c = CGPoint(x: 32, y: 32)
        let path = CGMutablePath()
        for k in 0..<8 {
            let angle = CGFloat(k) * .pi / 4
            let r: CGFloat = k % 2 == 0 ? 30 : 8
            let p = CGPoint(x: c.x + cos(angle) * r, y: c.y + sin(angle) * r)
            if k == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        ctx.addPath(path)
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fillPath()
    }
}
