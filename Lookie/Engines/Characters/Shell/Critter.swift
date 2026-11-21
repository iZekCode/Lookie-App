//
//  Critter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The shared SceneKit body of every character: `CritterMotion` moves it (follow, lean, squash, mood, sleep) and this class places the nodes and draws the face. The four animals subclass it, build their own body, add their own motion in `animate` and paint in `dabs`.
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
    var motion: CritterMotion
    var gazeBias = SIMD2<Float>.zero
    private var blinkStart: Float = -10
    private var nextBlink: Float = 2

    private(set) var eyes: [Toybox.Eye] = []
    private var browSigns: [Float] = []
    private var brows: [SCNNode] = []
    private var cheekNodes: [SCNNode] = []
    private var mouthNode: SCNNode?
    private let accentLift: Float

    var position: Spring3 {
        get { motion.position }
        set { motion.position = newValue }
    }
    var sizeScale: Float {
        get { motion.sizeScale }
        set { motion.sizeScale = newValue }
    }
    var sleepiness: Float {
        get { motion.sleepiness }
        set { motion.sleepiness = newValue }
    }
    var lean: SIMD3<Float> { motion.lean }
    var squash: Spring3 {
        get { motion.squash }
        set { motion.squash = newValue }
    }
    var clock: Float { motion.clock }
    var side: Float { motion.side }
    var mood: Mood { motion.mood }
    var face: Face { motion.face }
    var speed: Float { motion.speed }
    var currentScale: Float { motion.currentScale }

    init(kind: CritterKind, color: SIMD3<Float>, at start: SIMD3<Float>, accentLift: Float = 0.1) {
        self.kind = kind
        self.color = color
        self.accentLift = accentLift
        displayedColor = color
        motion = CritterMotion(at: start)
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

    func gulp() {
        squash.velocity += SIMD3(-3, 4, 0)
        flare(1)
        react(.excited, for: 0.45)
    }

    func react(_ mood: Mood, for seconds: Float) {
        motion.react(mood, for: seconds)
        if mood == .surprised { flare(0.8) }
    }

    // MARK: Per frame

    // Moves the whole character one frame; asleep, everything small slows to a crawl and the beat does not reach it.
    func update(dt rawDT: Float, target: SIMD3<Float>, visible: Bool, painting: Bool, beatPulse rawBeat: Float) {
        let tuning = CritterMotion.Tuning(followStiffness: followStiffness, followDamping: followDamping, leanAmount: leanAmount,
                                          bobRate: bobRate, bobHeight: bobHeight, facesMotion: facesMotion, heading: heading)
        let pose = motion.update(dt: rawDT, target: target, visible: visible, painting: painting, beatPulse: rawBeat, tuning: tuning)
        let dt = pose.dt
        let v = position.velocity
        let face = motion.face
        let mood = motion.mood
        let clock = motion.clock
        let sleepiness = motion.sleepiness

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

        bodyNode.simdPosition = pose.bodyPosition
        bodyNode.simdScale = SIMD3(repeating: pose.bodyScale)
        if let heading = pose.heading {
            leanNode.simdOrientation = heading * CritterMotion.orientation(euler: pose.lean)
        } else {
            leanNode.simdEulerAngles = pose.lean
        }
        squashNode.simdScale = pose.squashScale
        root.isHidden = pose.hidden
        animate(dt: dt, painting: painting, beatPulse: pose.beatPulse, scale: pose.bodyScale, hidden: pose.hidden)
    }

    // MARK: Heading

    typealias Heading = CritterMotion.Heading

    var facesMotion: Bool { false }
    var heading: Heading { Heading() }

    // MARK: Hooks for the four animals

    var followStiffness: Float { 95 }
    var followDamping: Float { 19.5 }
    var leanAmount: Float { 1 }
    var bobRate: Float { 2.2 }
    var bobHeight: Float { 0.02 }

    func flare(_ amount: Float) {}

    func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) {}

    func holdDabs(at point: SIMD2<Float>, radius: Float) -> [BrushDab] { [] }

    func dabs(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, speed: Float) -> [BrushDab] {
        [BrushDab(from: a, to: b, radius: radius, speed: speed)]
    }
}
