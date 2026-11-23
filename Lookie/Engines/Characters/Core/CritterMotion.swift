//
//  CritterMotion.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import simd

// How a character moves, without drawing it: it follows its target with a spring, grows in and shrinks away, leans and squashes, turns to the way it travels, and shows a mood on its face. SceneKit and RealityKit characters both read their pose from it.
nonisolated struct CritterMotion: Sendable {
    // The numbers each kind of character moves by.
    struct Tuning: Sendable {
        var followStiffness: Float = 95
        var followDamping: Float = 19.5
        var leanAmount: Float = 1
        var bobRate: Float = 2.2
        var bobHeight: Float = 0.02
        var facesMotion = false
        var heading = Heading()
    }

    // How a character that faces its travel stands at rest and turns when it moves left or right.
    struct Heading: Sendable {
        var idle: Float = 0
        var right: Float = 1.1
        var left: Float = -1.1
        var axis: SIMD3<Float> = SIMD3(0, 1, 0)
        var restPitch: Float = 0.3
        var pitch: Float = 0.55
    }

    // Where the parts of the body stand after one frame.
    struct Pose: Sendable {
        var bodyPosition: SIMD3<Float>
        var bodyScale: Float
        var lean: SIMD3<Float>
        // Set only for a character that faces its travel: its turn, which goes before the lean.
        var heading: simd_quatf?
        var squashScale: SIMD3<Float>
        var hidden: Bool
        // The frame time and beat after sleep has slowed them, for the character's own motion.
        var dt: Float
        var beatPulse: Float
    }

    var position: Spring3
    var sizeScale: Float = 1
    var sleepiness: Float = 0
    var lean = SIMD3<Float>.zero
    var squash = Spring3(SIMD3(1, 1, 1))
    private(set) var presence = Spring1(0)
    private(set) var clock: Float = 0
    private(set) var side: Float = 0
    private var travelDirection: Float = 1
    private(set) var mood: Mood = .calm
    private var reaction: (mood: Mood, until: Float)?
    private(set) var face = Face.target(for: .calm)

    init(at start: SIMD3<Float>) {
        position = Spring3(start)
    }

    var speed: Float { simd_length(position.velocity) }
    var currentScale: Float { max(presence.value, 0.001) * sizeScale }

    // Shows the character at full size straight away, instead of growing in.
    mutating func appearAtOnce() { presence = Spring1(1) }

    mutating func react(_ mood: Mood, for seconds: Float) {
        reaction = (mood, clock + seconds)
    }

    // Moves the character one frame; asleep, everything small slows to a crawl and the beat does not reach it.
    mutating func update(dt rawDT: Float, target: SIMD3<Float>, visible: Bool, painting: Bool, beatPulse rawBeat: Float,
                         tuning: Tuning) -> Pose {
        let pace = 1 - 0.95 * sleepiness
        let dt = rawDT * pace
        let beatPulse = rawBeat * (1 - sleepiness)
        clock += dt
        presence.step(to: visible ? 1 : 0, stiffness: 160, damping: 14, dt: dt)
        position.step(to: target, stiffness: tuning.followStiffness, damping: tuning.followDamping, dt: rawDT)
        let v = position.velocity

        let leanGoal = SIMD3(max(-0.45, min(0.45, -v.y * 0.1)),
                             max(-0.35, min(0.35, v.x * 0.1)),
                             max(-0.5, min(0.5, -v.x * 0.13))) * tuning.leanAmount
        lean += (leanGoal - lean) * min(1, dt * 8)
        if tuning.facesMotion { turnToTravel(velocity: v, dt: dt) }

        if let r = reaction, clock > r.until { reaction = nil }
        let activityMood: Mood = painting ? (speed > 1.8 ? .excited : .blowing) : .calm
        mood = reaction?.mood ?? activityMood
        face = Face.mix(face, Face.target(for: mood), min(1, dt * 12))

        let stretch = 1 + smoothStep(0.05, 3, speed) * 0.1
        let beat = beatPulse * 0.07
        let puff = face.cheeks * (0.08 + 0.04 * sin(clock * 16))
        squash.step(to: SIMD3(1 / stretch + beat + puff * 0.5, stretch - beat * 0.8, 1 + puff),
                    stiffness: 220, damping: 9, dt: dt)

        let bob = sin(clock * tuning.bobRate) * tuning.bobHeight
        return Pose(bodyPosition: position.value + SIMD3(0, bob * (1 - sleepiness), 0),
                    bodyScale: currentScale * (painting ? 1.08 : 1),
                    lean: lean,
                    heading: tuning.facesMotion ? headingOrientation(tuning.heading) : nil,
                    squashScale: squash.value,
                    hidden: presence.value < 0.01 && !visible,
                    dt: dt, beatPulse: beatPulse)
    }

    private func headingOrientation(_ h: Heading) -> simd_quatf {
        let angle = side >= 0 ? h.idle + (h.right - h.idle) * side : h.idle + (h.left - h.idle) * -side
        let tip = h.restPitch + (h.pitch - h.restPitch) * abs(side)
        return simd_quatf(angle: tip, axis: SIMD3(1, 0, 0)) * simd_quatf(angle: angle, axis: h.axis)
    }

    private mutating func turnToTravel(velocity v: SIMD3<Float>, dt: Float) {
        if abs(v.x) > 0.2 { travelDirection = v.x > 0 ? 1 : -1 }
        let moving = smoothStep(0.15, 0.6, simd_length(SIMD2(v.x, v.y)))
        side += (travelDirection * moving - side) * min(1, dt * 6)
    }

    // The turn for these Euler angles, the way SceneKit reads a node's `eulerAngles`: by x first, then y, then z.
    static func orientation(euler e: SIMD3<Float>) -> simd_quatf {
        simd_quatf(angle: e.z, axis: SIMD3(0, 0, 1)) * simd_quatf(angle: e.y, axis: SIMD3(0, 1, 0))
            * simd_quatf(angle: e.x, axis: SIMD3(1, 0, 0))
    }
}
