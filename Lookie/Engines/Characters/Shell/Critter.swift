//
//  Critter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The shared body of every character: it follows its target with a spring, leans and squashes, shows a mood on its face and can fall asleep. The four animals subclass it, build their own body, add their own motion in `animate` and paint in `dabs`.
class Critter {
    let kind: CritterKind
    let root = SCNNode()
    let bodyNode = SCNNode()
    let leanNode = SCNNode()
    let squashNode = SCNNode()
    let bodyMaterial: SCNMaterial
    let accentMaterial: SCNMaterial

    let color: SIMD3<Float>
    private(set) var displayedColor: SIMD3<Float>
    var position: Spring3
    var sizeScale: Float = 1
    var sleepiness: Float = 0
    var lean = SIMD3<Float>.zero
    var squash = Spring3(SIMD3(1, 1, 1))
    private(set) var presence = Spring1(0)
    private(set) var clock: Float = 0
    var gazeBias = SIMD2<Float>.zero
    private(set) var side: Float = 0
    private var travelDirection: Float = 1
    private var blinkStart: Float = -10
    private var nextBlink: Float = 2

    private(set) var mood: Mood = .calm
    private var reaction: (mood: Mood, until: Float)?
    private(set) var face = Face.target(for: .calm)
    private(set) var eyes: [Toybox.Eye] = []
    private var browSigns: [Float] = []
    private var brows: [SCNNode] = []
    private var cheekNodes: [SCNNode] = []
    private var mouthNode: SCNNode?
    private let accentLift: Float

    var speed: Float { simd_length(position.velocity) }
    var currentScale: Float { max(presence.value, 0.001) * sizeScale }

    init(kind: CritterKind, color: SIMD3<Float>, at start: SIMD3<Float>, accentLift: Float = 0.1) {
        self.kind = kind
        self.color = color
        self.accentLift = accentLift
        displayedColor = color
        position = Spring3(start)
        bodyMaterial = Toybox.balloon(color, wobble: 0.004, speed: 6)
        accentMaterial = Toybox.balloon(color, wobble: 0.003, speed: 8)
        root.addChildNode(bodyNode)
        bodyNode.addChildNode(leanNode)
        leanNode.addChildNode(squashNode)
        bodyNode.simdPosition = start
        bodyNode.simdScale = SIMD3(repeating: 0.001)
    }

    // MARK: Face

    struct EyeSpot {
        var position: SIMD3<Float>
        var yaw: Float
        var browSign: Float
    }

    // Gives the character googly eyes with brows, blushing cheeks and pouty lips.
    func addFace(eyes spots: [EyeSpot], eyeRadius: Float, mouth: SIMD3<Float>, mouthYaw: Float = 0,
                 mouthRadius: Float, cheeks: [SIMD3<Float>], parent: SCNNode? = nil) {
        let host = parent ?? squashNode
        let browMaterial = Toybox.balloon(SIMD3(0.15, 0.1, 0.12), wobble: 0, roughness: 0.4)
        for spot in spots {
            let facing = SCNNode()
            facing.simdPosition = spot.position
            facing.simdEulerAngles = SIMD3(0, spot.yaw, 0)
            host.addChildNode(facing)
            let eye = Toybox.eye(radius: eyeRadius)
            facing.addChildNode(eye.root)
            eyes.append(eye)
            let brow = Toybox.node(SCNCapsule(capRadius: CGFloat(eyeRadius * 0.18), height: CGFloat(eyeRadius * 1.1)),
                                   browMaterial)
            facing.addChildNode(brow)
            brows.append(brow)
            browSigns.append(spot.browSign)
        }
        let blush = Toybox.blush()
        for p in cheeks {
            let cheek = SCNNode(geometry: SCNSphere(radius: CGFloat(eyeRadius * 0.5)))
            cheek.geometry?.materials = [blush]
            cheek.simdScale = SIMD3(1.3, 0.75, 0.3)
            cheek.simdPosition = p
            host.addChildNode(cheek)
            cheekNodes.append(cheek)
        }
        let lips = Toybox.lips(radius: mouthRadius, color: SIMD3(1.0, 0.45, 0.55))
        lips.simdPosition = mouth
        lips.simdEulerAngles = SIMD3(0, mouthYaw, 0)
        host.addChildNode(lips)
        mouthNode = lips
    }

    // MARK: Reactions

    // A big gulp when it starts a new line.
    func gulp() {
        squash.velocity += SIMD3(-3, 4, 0)
        flare(1)
        react(.excited, for: 0.45)
    }

    // A short feeling that wins over what the character is doing, for a few seconds.
    func react(_ mood: Mood, for seconds: Float) {
        reaction = (mood, clock + seconds)
        if mood == .surprised { flare(0.8) }
    }

    // MARK: Per frame

    // Moves the whole character one frame; asleep, everything small slows to a crawl and the beat does not reach it.
    func update(dt rawDT: Float, target: SIMD3<Float>, visible: Bool, painting: Bool, beatPulse rawBeat: Float) {
        let pace = 1 - 0.95 * sleepiness
        let dt = rawDT * pace
        let beatPulse = rawBeat * (1 - sleepiness)
        clock += dt
        presence.step(to: visible ? 1 : 0, stiffness: 160, damping: 14, dt: dt)
        position.step(to: target, stiffness: followStiffness, damping: followDamping, dt: rawDT)
        let v = position.velocity

        let leanGoal = SIMD3(max(-0.45, min(0.45, -v.y * 0.1)),
                             max(-0.35, min(0.35, v.x * 0.1)),
                             max(-0.5, min(0.5, -v.x * 0.13))) * leanAmount
        lean += (leanGoal - lean) * min(1, dt * 8)
        if facesMotion { turnToTravel(velocity: v, dt: dt) }

        if let r = reaction, clock > r.until { reaction = nil }
        let activityMood: Mood = painting ? (speed > 1.8 ? .excited : .blowing) : .calm
        mood = reaction?.mood ?? activityMood
        face = Face.mix(face, Face.target(for: mood), min(1, dt * 12))

        let stretch = 1 + smoothStep(0.05, 3, speed) * 0.1
        let beat = beatPulse * 0.07
        let puff = face.cheeks * (0.08 + 0.04 * sin(clock * 16))
        squash.step(to: SIMD3(1 / stretch + beat + puff * 0.5, stretch - beat * 0.8, 1 + puff),
                    stiffness: 220, damping: 9, dt: dt)

        bodyMaterial.diffuse.contents = Paint.platform(displayedColor)
        accentMaterial.diffuse.contents = Paint.platform(displayedColor * (1 - accentLift) + SIMD3(repeating: accentLift))

        if clock - blinkStart > nextBlink {
            blinkStart = clock
            nextBlink = Float.random(in: 2...5)
        }
        let lid = Toybox.blinkScale(clock - blinkStart) * (1 - face.squint * 0.8) * (1 - 0.93 * sleepiness)
        let gaze = (SIMD2(max(-0.8, min(0.8, v.x * 0.3)),
                          max(-0.8, min(0.8, v.y * 0.3)) + (mood == .surprised ? 0.4 : 0)) + gazeBias) * (1 - sleepiness)
        for (i, eye) in eyes.enumerated() {
            eye.root.simdScale = SIMD3(face.eyeScale, lid * face.eyeScale, 1)
            eye.pupil.isHidden = face.squint > 0.6
            Toybox.look(eye, toward: gaze)
            let r = eye.radius
            brows[i].simdPosition = SIMD3(0, r * (1.25 + face.browLift * 0.35) * face.eyeScale, r * 0.45)
            brows[i].simdEulerAngles = SIMD3(0, 0, Float.pi / 2 + browSigns[i] * face.browTilt)
        }
        for cheek in cheekNodes { cheek.opacity = CGFloat(face.blush) }
        if let mouthNode {
            let chomp = painting ? 0.15 * sin(clock * 14) : 0
            let m = face.mouth + chomp
            mouthNode.simdScale = SIMD3(m, m, 1)
        }

        let scale = currentScale * (painting ? 1.08 : 1)
        bodyNode.simdPosition = position.value + SIMD3(0, bob * (1 - sleepiness), 0)
        bodyNode.simdScale = SIMD3(repeating: scale)
        if facesMotion {
            leanNode.simdOrientation = headingOrientation * Self.orientation(euler: lean)
        } else {
            leanNode.simdEulerAngles = lean
        }
        squashNode.simdScale = squash.value
        let hidden = presence.value < 0.01 && !visible
        root.isHidden = hidden
        animate(dt: dt, painting: painting, beatPulse: beatPulse, scale: scale, hidden: hidden)
    }

    // MARK: Heading

    // How a character that faces its travel stands at rest and turns when it moves left or right.
    struct Heading {
        var idle: Float = 0
        var right: Float = 1.1
        var left: Float = -1.1
        var axis: SIMD3<Float> = SIMD3(0, 1, 0)
        var restPitch: Float = 0.3
        var pitch: Float = 0.55
    }

    var facesMotion: Bool { false }
    var heading: Heading { Heading() }

    private var headingOrientation: simd_quatf {
        let h = heading
        let angle = side >= 0 ? h.idle + (h.right - h.idle) * side : h.idle + (h.left - h.idle) * -side
        let tip = h.restPitch + (h.pitch - h.restPitch) * abs(side)
        return simd_quatf(angle: tip, axis: SIMD3(1, 0, 0)) * simd_quatf(angle: angle, axis: h.axis)
    }

    private func turnToTravel(velocity v: SIMD3<Float>, dt: Float) {
        if abs(v.x) > 0.2 { travelDirection = v.x > 0 ? 1 : -1 }
        let moving = smoothStep(0.15, 0.6, simd_length(SIMD2(v.x, v.y)))
        side += (travelDirection * moving - side) * min(1, dt * 6)
    }

    private static func orientation(euler e: SIMD3<Float>) -> simd_quatf {
        simd_quatf(angle: e.z, axis: SIMD3(0, 0, 1)) * simd_quatf(angle: e.y, axis: SIMD3(0, 1, 0))
            * simd_quatf(angle: e.x, axis: SIMD3(1, 0, 0))
    }

    // MARK: Hooks for the four animals

    var followStiffness: Float { 95 }
    var followDamping: Float { 19.5 }
    var leanAmount: Float { 1 }
    var holdProgress: Float? { nil }
    var bob: Float { sin(clock * 2.2) * 0.02 }

    // A little kick of secondary motion (legs splay, wings flutter).
    func flare(_ amount: Float) {}

    // Secondary motion of the animal's own parts, after the body is placed for this frame.
    func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {}

    // Extra paint around the brush point while the fist stays closed and still (the characters ooze it outward).
    func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] { [] }

    // The paint this animal lays for the brush path a to b while its fist is closed.
    func dabs(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, speed: Float) -> [BrushDab] {
        [BrushDab(from: a, to: b, radius: radius, speed: speed)]
    }
}
