//
//  RealityCritter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Foundation
import RealityKit
import UIKit
import simd

// One of the five Blender characters drawn with RealityKit: `CritterMotion` moves it (follow, lean, squash, sleep) and `CastMotion` says when its travel clip takes over from its calm clip and turns it towards the way it goes. The model hangs in as soon as the files are read.
@MainActor
final class RealityCritter {
    let kind: CritterKind
    let color: SIMD3<Float>?
    let root = Entity()
    private let bodyEntity = Entity()
    private let leanEntity = Entity()
    private let squashEntity = Entity()
    private let holder = Entity()
    private let look: CastLook
    private(set) var motion: CritterMotion
    private var cast = CastMotion()
    private(set) var isHung = false
    private var animal: RealityCastModels.Animal?
    private var playing: AnimationPlaybackController?
    private var showsTravel = false
    private var press = Spring1(0)
    // How big one unit of the model is drawn right now, sideways, with every squash counted in.
    private(set) var drawnScale: Float = 0
    private static let crossFade: TimeInterval = 0.25

    var sizeScale: Float {
        get { motion.sizeScale }
        set { motion.sizeScale = newValue }
    }
    var sleepiness: Float {
        get { motion.sleepiness }
        set { motion.sleepiness = newValue }
    }
    var position: Spring3 { motion.position }
    var speed: Float { motion.speed }

    init(kind: CritterKind, color: SIMD3<Float>?, at start: SIMD3<Float>) {
        self.kind = kind
        self.color = color
        look = CastLook.look(for: kind)
        motion = CritterMotion(at: start)
        root.addChild(bodyEntity)
        bodyEntity.addChild(leanEntity)
        leanEntity.addChild(squashEntity)
        squashEntity.addChild(holder)
        holder.scale = SIMD3(repeating: look.scale)
        holder.position = -look.centre * look.scale
        bodyEntity.position = start
        bodyEntity.scale = SIMD3(repeating: 0.001)
        hangAnimal()
    }

    // Called with the model once it hangs in, so the scene can light it.
    var whenHung: ((Entity) -> Void)? {
        didSet { if isHung { whenHung?(holder) } }
    }

    func appearAtOnce() { motion.appearAtOnce() }

    func react(_ mood: Mood, for seconds: Float) {
        motion.react(mood, for: seconds)
        if mood == .surprised { flare(0.8) }
    }

    // A big swallow of paint as a stroke starts: it squashes, puffs up and looks excited.
    func gulp() {
        motion.squash.velocity += SIMD3(-3, 4, 0)
        flare(1)
        react(.excited, for: 0.45)
    }

    private func flare(_ amount: Float) {
        motion.squash.velocity += SIMD3(0, 2, 0) * amount
    }

    // Moves the whole character one frame; asleep, everything small slows to a crawl.
    func update(dt: Float, target: SIMD3<Float>, visible: Bool, painting: Bool, beatPulse: Float) {
        if !isHung { hangAnimal() }
        let tuning = CritterMotion.Tuning(followStiffness: look.followStiffness, followDamping: look.followDamping,
                                          bobRate: look.bobRate, bobHeight: look.bobHeight)
        let pose = motion.update(dt: dt, target: target, visible: visible, painting: painting, beatPulse: beatPulse, tuning: tuning)
        bodyEntity.position = pose.bodyPosition
        bodyEntity.scale = SIMD3(repeating: pose.bodyScale)
        let lean = CritterMotion.orientation(euler: pose.lean)
        leanEntity.orientation = pose.heading.map { $0 * lean } ?? lean
        press.step(to: kind == .frog && painting ? 1 : 0, stiffness: 180, damping: 26, dt: dt)
        squashEntity.scale = pose.squashScale * (SIMD3(repeating: 1) + (WipeShape.press - 1) * press.value)
        drawnScale = pose.bodyScale * squashEntity.scale.x * look.scale
        root.isEnabled = !pose.hidden

        cast.update(dt: pose.dt, painting: painting, hidden: pose.hidden, speed: motion.speed, velocityX: motion.position.velocity.x)
        let travels = (kind == .frog && painting) || (showsTravel ? cast.moveBlend > 0.45 : cast.moveBlend > 0.55)
        if travels != showsTravel {
            showsTravel = travels
            play(fade: Self.crossFade)
        }
        playing?.speed = max(0.05, 1 - 0.95 * motion.sleepiness)
        holder.orientation = simd_quatf(angle: cast.turn, axis: SIMD3(0, 1, 0))
    }

    func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] {
        cast.holdDabs(at: point, radius: radius)
    }

    // Makes every colour of a hung model more vivid by `amount` (1 leaves it), moving it away from its own grey.
    static func saturate(_ entity: Entity, by amount: Float) {
        guard amount != 1 else { return }
        var stack = [entity]
        while let next = stack.popLast() {
            stack.append(contentsOf: next.children)
            guard var model = next.components[ModelComponent.self] else { continue }
            model.materials = model.materials.map { material in
                guard var lit = material as? PhysicallyBasedMaterial else { return material }
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                lit.baseColor.tint.getRed(&r, green: &g, blue: &b, alpha: &a)
                let colour = SIMD3(Float(r), Float(g), Float(b))
                let grey = simd_dot(colour, SIMD3(0.2126, 0.7152, 0.0722))
                let vivid = simd_clamp(SIMD3(repeating: grey) + (colour - SIMD3(repeating: grey)) * amount, SIMD3(repeating: 0), SIMD3(repeating: 1))
                lit.baseColor.tint = UIColor(red: CGFloat(vivid.x), green: CGFloat(vivid.y), blue: CGFloat(vivid.z), alpha: a)
                return lit
            }
            next.components.set(model)
        }
    }

    private func hangAnimal() {
        guard let animal = RealityCastModels.shared.animal(for: kind) else { return }
        isHung = true
        self.animal = animal
        holder.addChild(animal.entity)
        play(fade: 0)
        whenHung?(holder)
    }

    // Plays the calm clip or the travel clip, fading from the one before. (RealityKit's layer blend weights move the character away from its spot, so the clips take turns instead of mixing.)
    private func play(fade: TimeInterval) {
        guard let animal, let clip = showsTravel ? animal.moving ?? animal.resting : animal.resting else { return }
        playing = animal.animated.playAnimation(clip.repeat(), transitionDuration: fade, startsPaused: false)
    }
}
