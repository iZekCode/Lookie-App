//
//  GalleryHall.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import SceneKit
import UIKit

// A quiet treehouse walk: every painting hangs on its own wooden partition in one long row, and the camera walks along it while the four animals watch from the bottom. Camera hands can swipe along the row, rest on a button, or hold a fist over the painting.
@Observable
final class GalleryHall {
    private struct Slot {
        let id: Painting.ID
        let material: SCNMaterial
        var detail = HallDetail.none
        var generation = 0
    }

    // A camera hand drawn over the hall, in view UV.
    struct Cursor: Identifiable, Equatable {
        var slot: Int
        var position: SIMD2<Float>
        var fist: Bool
        var id: Int { slot }
    }

    // The id `onPress` gets when a fist is held over the painting.
    static let paintingID = HallHands.paintingID

    private(set) var cursors: [Cursor] = []
    private(set) var paintingFrame = CGRect.zero
    private(set) var fistProgress: Double?
    private(set) var dwell: (id: String, progress: Double)?

    @ObservationIgnored var onSwipe: ((SwipeDetector.Swipe) -> Void)?
    @ObservationIgnored var onPress: ((String) -> Void)?
    @ObservationIgnored var targets: [HoverTarget] = []

    @ObservationIgnored let scene = SCNScene()
    @ObservationIgnored let cameraNode = SCNNode()

    @ObservationIgnored private let row = SCNNode()
    @ObservationIgnored private let rig = SCNNode()
    @ObservationIgnored private let thumbnails: GalleryThumbnails
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private let hands = HandInput()
    @ObservationIgnored private var hallHands = HallHands()
    @ObservationIgnored private var slots: [Slot] = []
    @ObservationIgnored private var visitors: [(critter: Critter, home: SIMD3<Float>)] = []
    @ObservationIgnored private var walk = HallWalk()
    @ObservationIgnored private var clock: Float = 0
    @ObservationIgnored private var cameraDistance: Float = 9.2

    @ObservationIgnored private let tanHalfFOV = Float(tan(17.0 * Double.pi / 180))
    private static let cameraY: Float = 0.15
    private static let visitorZ: Float = 2.6

    init(thumbnails: GalleryThumbnails) {
        self.thumbnails = thumbnails
        build()
        hallHands.reset()
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: Float(dt)) }
    }

    func start() {
        hallHands.reset()
        frameDriver.start()
    }

    func stop() {
        frameDriver.stop()
        hands.reset()
        hallHands.reset()
        dwell = nil
        fistProgress = nil
        cursors = []
    }

    func ingest(_ frame: HandFrame) { hands.ingest(frame) }

    // Keeps the framed painting and the row of animals in view for any screen shape; the animals stand along the bottom edge, cut off a little.
    func layout(size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let aspect = Float(size.width / size.height)
        let needHalfW: Float = 3.1
        let needHalfH: Float = 2.75
        cameraDistance = max(needHalfH / tanHalfFOV, needHalfW / (tanHalfFOV * aspect))
        placeCamera()
        let artHalfH = cameraDistance * tanHalfFOV
        let artHalfW = artHalfH * aspect
        let artCenterV = 0.5 - (HallPartition.artY - Self.cameraY) / (2 * artHalfH)
        paintingFrame = CGRect(x: CGFloat(0.5 - HallPartition.artSize.x / (4 * artHalfW)),
                               y: CGFloat(artCenterV - HallPartition.artSize.y / (4 * artHalfH)),
                               width: CGFloat(HallPartition.artSize.x / (2 * artHalfW)),
                               height: CGFloat(HallPartition.artSize.y / (2 * artHalfH)))
        let halfH = (cameraDistance - Self.visitorZ) * tanHalfFOV
        let halfW = halfH * aspect
        let bottom = Self.cameraY - halfH
        let spacing = min(1.05, halfW * 2 / Float(visitors.count))
        for k in visitors.indices {
            let x = (Float(k) - Float(visitors.count - 1) / 2) * spacing
            visitors[k].home = SIMD3(x, bottom + 0.5 + (k % 2 == 0 ? 0 : 0.08), Self.visitorZ)
            visitors[k].critter.gazeBias = SIMD2(-x * 0.12, 0.55)
        }
    }

    // Hangs these paintings (newest first) along the row, replacing what hung before.
    func hang(_ ids: [Painting.ID]) {
        row.childNodes.forEach { $0.removeFromParentNode() }
        slots = ids.enumerated().map { k, id in
            let material = HallPartition.canvasMaterial()
            row.addChildNode(HallPartition.node(at: Float(k) * HallWalk.spacing, canvas: material))
            return Slot(id: id, material: material)
        }
        walk.go(to: min(walk.index, max(slots.count - 1, 0)), animated: false)
        placeCamera()
        loadTextures()
    }

    // Walks to stand in front of painting `index`; jumps there when not animated.
    func focus(_ index: Int, animated: Bool = true) {
        guard slots.indices.contains(index) else { return }
        walk.go(to: index, animated: animated)
        placeCamera()
        loadTextures()
    }

    // The animals cheer the painting in front of them, with confetti.
    func cheer() {
        for (k, visitor) in visitors.enumerated() {
            visitor.critter.squash.velocity += SIMD3(-2, 3, 0)
            visitor.critter.react(.happy, for: 1.6 + Float(k) * 0.1)
        }
        guard slots.indices.contains(walk.index) else { return }
        Toybox.confetti(in: scene, at: SIMD3(Float(walk.index) * HallWalk.spacing,
                                             HallPartition.artY + HallPartition.artSize.y * 0.5, 0.6))
    }

    // MARK: Pictures

    private func loadTextures() {
        for k in slots.indices {
            let want = HallDetail.wanted(index: k, focused: walk.index)
            guard want != slots[k].detail else { continue }
            slots[k].detail = want
            slots[k].generation += 1
            let generation = slots[k].generation
            let id = slots[k].id
            guard want != .none else {
                slots[k].material.diffuse.contents = HallPartition.blankCanvas
                continue
            }
            let pixels = want == .thumbnail ? GalleryThumbnails.hallPixels : GalleryThumbnails.fullPixels
            Task { [weak self, thumbnails] in
                let image = await thumbnails.image(for: id, maxPixels: pixels)
                guard let self, let image, self.slots.indices.contains(k), self.slots[k].id == id,
                      self.slots[k].generation == generation else { return }
                self.slots[k].material.diffuse.contents = image
            }
        }
    }

    // MARK: Scene

    private func build() {
        scene.background.contents = HallBackdrop.image()
        scene.lightingEnvironment.contents = Studio.environment()
        scene.lightingEnvironment.intensity = 0.8

        let camera = SCNCamera()
        camera.fieldOfView = 34
        camera.zNear = 0.1
        camera.zFar = 50
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.exposureOffset = -0.2
        camera.screenSpaceAmbientOcclusionIntensity = 0.5
        camera.screenSpaceAmbientOcclusionRadius = 0.3
        camera.vignettingIntensity = 0.3
        camera.vignettingPower = 0.8
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)
        scene.rootNode.addChildNode(row)

        // One shadow-casting light that walks with the camera keeps a long row cheap.
        let track = SCNLight()
        track.type = .spot
        track.intensity = 1100
        track.color = UIColor(red: 1, green: 0.97, blue: 0.92, alpha: 1)
        track.spotInnerAngle = 25
        track.spotOuterAngle = 80
        track.castsShadow = true
        track.shadowMode = .deferred
        track.shadowRadius = 12
        track.shadowSampleCount = 16
        track.shadowColor = UIColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 0.4)
        track.shadowMapSize = CGSize(width: 2048, height: 2048)
        track.zNear = 1
        track.zFar = 30
        let trackNode = SCNNode()
        trackNode.light = track
        trackNode.simdPosition = SIMD3(-1.5, 5.5, 7)
        trackNode.simdLook(at: SIMD3(0, HallPartition.artY - 0.3, 0))
        rig.addChildNode(trackNode)
        scene.rootNode.addChildNode(rig)

        let fill = SCNLight()
        fill.type = .ambient
        fill.intensity = 380
        fill.color = UIColor(red: 0.92, green: 0.94, blue: 1, alpha: 1)
        let fillNode = SCNNode()
        fillNode.light = fill
        scene.rootNode.addChildNode(fillNode)

        for kind in CritterKind.gardenCast {
            let home = SIMD3<Float>(0, -2, Self.visitorZ)
            let critter = kind.make(color: kind.signatureColor, at: home)
            critter.sizeScale = 1.7
            scene.rootNode.addChildNode(critter.root)
            visitors.append((critter, home))
        }
        layout(size: CGSize(width: 16, height: 10))
    }

    private func placeCamera() {
        cameraNode.simdPosition = SIMD3(walk.x, Self.cameraY + walk.bob, cameraDistance)
        rig.simdPosition = SIMD3(walk.x, 0, 0)
    }

    private func readHands(dt: Float) {
        let now = CACurrentMediaTime()
        let states = hands.advance(dt: dt, now: now)
        let events = hallHands.update(states, dt: Double(dt), now: now, targets: targets, paintingFrame: paintingFrame,
                                      settled: walk.isSettled && !slots.isEmpty)
        let ring = hallHands.dwell
        if ring?.id != dwell?.id || ring?.progress != dwell?.progress { dwell = ring }
        if hallHands.fistProgress != fistProgress { fistProgress = hallHands.fistProgress }
        let next = states.filter(\.tracking).map { Cursor(slot: $0.slot, position: $0.position, fist: $0.pose == .fist) }
        if next != cursors { cursors = next }
        for event in events {
            switch event {
            case .swipe(let direction): onSwipe?(direction)
            case .press(let id): onPress?(id)
            }
        }
    }

    private func tick(dt: Float) {
        clock += dt
        if !walk.isSettled {
            walk.advance(dt: dt)
            placeCamera()
        }
        readHands(dt: dt)
        let pulse = exp(-(clock * 2).truncatingRemainder(dividingBy: 1) * 6)
        let follow = SIMD3<Float>(walk.x, 0, 0)
        for (k, visitor) in visitors.enumerated() {
            let t = clock * 0.8 + Float(k) * 1.3
            let sway = SIMD3<Float>(sin(t) * 0.05, sin(t * 1.7) * 0.03, 0)
            visitor.critter.update(dt: dt, target: visitor.home + follow + sway, visible: true, painting: false,
                                   beatPulse: pulse * 0.4)
        }
    }
}
