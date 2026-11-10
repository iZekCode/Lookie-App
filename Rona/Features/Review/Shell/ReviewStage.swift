//
//  ReviewStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Observation
import QuartzCore
import SceneKit
import UIKit
import simd

// The review page's brain: it plays the painting's process first, then the bare canvas stays still while the paint, on a springy see-through sheet, is held and let go; it also reads the hover-and-hold buttons and saves.
@Observable
final class ReviewStage {
    struct Cursor: Equatable, Identifiable {
        var slot: Int
        var position: SIMD2<Float>
        var fist: Bool
        var id: Int { slot }
    }

    private(set) var flow = ReviewFlow()
    private(set) var cursors: [Cursor] = []
    private(set) var dwell: (id: String, progress: Double)?
    private(set) var replay: TimelapseStage?

    @ObservationIgnored var onFinish: ((ReviewOutcome) -> Void)?
    @ObservationIgnored var targets: [HoverTarget] = []
    @ObservationIgnored var pointer: SIMD2<Float>? {
        didSet {
            if let pointer, let oldValue {
                pointerVelocity = (pointer - oldValue) / Float(max(CACurrentMediaTime() - pointerTime, 1.0 / 120))
            } else {
                pointerVelocity = .zero
            }
            pointerTime = CACurrentMediaTime()
        }
    }

    @ObservationIgnored let draft: ReviewDraft
    @ObservationIgnored let scene = SCNScene()
    @ObservationIgnored let cameraNode = SCNNode()
    @ObservationIgnored let solver = SheetSolver()
    @ObservationIgnored let gestures = SheetGestures()
    @ObservationIgnored private let saver: ReviewSaver?
    @ObservationIgnored private let audio: GrooveEngine?
    @ObservationIgnored private let hands = HandInput()
    @ObservationIgnored private let sheet = SCNNode()
    @ObservationIgnored private let material = SCNMaterial()
    @ObservationIgnored private let canvasMaterial = SCNMaterial()
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private var ripples = SheetRipples()
    @ObservationIgnored private var aspect: Float = 16 / 10
    @ObservationIgnored private var halfHeight: Float = 3
    @ObservationIgnored private var pointerVelocity = SIMD2<Float>.zero
    @ObservationIgnored private var pointerTime: Double = 0
    @ObservationIgnored private var meshIsFlat = false
    @ObservationIgnored private var hover = HoverDwell()
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var playedFirstReplay = false
    @ObservationIgnored private lazy var texcoordSource = Self.makeTexcoords()
    @ObservationIgnored private lazy var element = Self.makeElement()

    static let canvasDepth: Float = -0.3

    // A page that only shows a saved painting has no saver, and so nothing to save.
    init(draft: ReviewDraft, saver: ReviewSaver?, audio: GrooveEngine? = nil) {
        self.draft = draft
        self.saver = saver
        self.audio = audio
        build()
        canvasMaterial.diffuse.contents = draft.photos.canvas
        material.diffuse.contents = draft.photos.paint
        hover.requireRelease()
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: Float(dt)) }
        updateMesh()
    }

    // The first time the page opens, the painting's process plays at once; later opens (a screen turn, a wake-up) do not replay it.
    func start() {
        frameDriver.start()
        guard !playedFirstReplay else { return }
        playedFirstReplay = true
        startReplay()
    }

    func stop() {
        replay?.stop()
        replay = nil
        frameDriver.stop()
        hands.reset()
        pointer = nil
        gestures.reset(solver: solver)
        cursors = []
        dwell = nil
    }

    func ingest(_ frame: HandFrame) { hands.ingest(frame) }

    var canReplay: Bool { draft.recording?.canReplay == true }

    // Takes a choice from a touch or a finished hover-and-hold, also while the replay plays ("Ulangi" starts it over); the first one wins and later ones do nothing.
    func choose(_ choice: ReviewChoice) {
        guard flow.canChoose else { return }
        stopReplay()
        if choice == .replay {
            if startReplay() { audio?.play(.honk) }
            return
        }
        let startsSave = flow.choose(choice)
        audio?.play(.honk)
        if startsSave {
            saveTask = Task { await save() }
        } else if case .finished(let outcome) = flow.step {
            onFinish?(outcome)
        }
    }

    // Closes a replay that is still playing, so a choice made during it takes over at once.
    private func stopReplay() {
        replay?.stop()
        replay = nil
    }

    // Opens the replay over the painting; a hand still resting where a button was does not press anything when it ends.
    @discardableResult
    private func startReplay() -> Bool {
        guard replay == nil, let recording = draft.recording, recording.canReplay else { return false }
        let replay = TimelapseStage(recording: recording, finalImage: UIImage(cgImage: draft.photos.whole), audio: audio,
                                    camera: draft.cameraTimelapse)
        replay.onFinish = { [weak self] in
            self?.replay = nil
            self?.hover.requireRelease()
        }
        self.replay = replay
        return true
    }

    private func save() async {
        guard let saver else {
            flow.saveFailed()
            return
        }
        do {
            let painting = try await saver.save(draft)
            flow.saveSucceeded(id: painting.id)
            if case .finished(let outcome) = flow.step { onFinish?(outcome) }
        } catch {
            flow.saveFailed()
        }
    }

    // Frames the sheet to cover the whole window, like the replay's saved picture; a sliver of the edge may be cut and the buttons sit on top.
    func layout(size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        aspect = Float(size.width / size.height)
        let sheet = SheetSolver.size
        halfHeight = min(sheet.y * 0.5, sheet.x * 0.5 / aspect)
        cameraNode.camera?.orthographicScale = Double(halfHeight)
    }

    func sheetPoint(fromView uv: SIMD2<Float>) -> SIMD2<Float> {
        SIMD2((uv.x - 0.5) * 2 * halfHeight * aspect, (0.5 - uv.y) * 2 * halfHeight)
    }

    private var viewToSheetScale: SIMD2<Float> { SIMD2(2 * halfHeight * aspect, -2 * halfHeight) }

    // MARK: - Frame

    func tick(dt: Float) {
        let states = hands.advance(dt: dt, now: CACurrentMediaTime())
        var sheetHands = states.map {
            SheetHand(slot: $0.slot, pose: $0.pose, position: sheetPoint(fromView: $0.position),
                      velocity: $0.velocity * viewToSheetScale, tracking: $0.tracking)
        }
        if let pointer {
            sheetHands.append(SheetHand(slot: 2, pose: .fist, position: sheetPoint(fromView: pointer),
                                        velocity: pointerVelocity * viewToSheetScale, tracking: true))
        }

        if replay != nil { sheetHands = [] }
        let hovering = updateDwell(states, dt: Double(dt))
        if hovering { sheetHands.removeAll { $0.slot < 2 && $0.pose != .fist } }

        for event in gestures.update(hands: sheetHands, dt: dt, solver: solver) { react(to: event) }
        solver.step(Double(dt))
        ripples.advance(dt: dt)
        updateMesh()

        let next = states.filter(\.tracking).map { Cursor(slot: $0.slot, position: $0.position, fist: $0.pose == .fist) }
        if next != cursors { cursors = next }
    }

    private func react(to event: SheetGestures.Event) {
        switch event {
        case .grabbed(let p):
            ripples.add(at: p, strength: 0.25)
            audio?.play(.sproing, pan: pan(p))
        case .released(let p):
            ripples.add(at: p, strength: 0.6)
            audio?.play(.wobble, pan: pan(p))
        case let .pushed(p, strength):
            ripples.add(at: p, strength: strength)
            audio?.play(strength > 0.6 ? .splat : .splash, a: strength, pan: pan(p))
        case .stretchStarted:
            audio?.play(.whistleUp)
        case .stretchEnded(let p):
            ripples.add(at: p, strength: 0.5)
            audio?.play(.whistleDown)
        }
    }

    private func pan(_ p: SIMD2<Float>) -> Float { min(max(p.x / (SheetSolver.size.x * 0.5), -1), 1) }

    // An open hand resting on a button fills its ring; a full ring presses it once until the hand leaves.
    private func updateDwell(_ states: [HandState], dt: Double) -> Bool {
        let open = states.filter { $0.tracking && $0.pose != .fist }
        let hit = flow.canChoose ? targets.first { target in
            open.contains { target.frame.contains(CGPoint(x: CGFloat($0.position.x), y: CGFloat($0.position.y))) }
        } : nil
        let pressed = hover.update(hoveredID: hit?.id, dt: dt)
        let ring = hover.progress.map { (id: $0.id, progress: $0.value) }
        if ring?.id != dwell?.id || ring?.progress != dwell?.progress { dwell = ring }
        if let pressed, let choice = ReviewChoice(rawValue: pressed) { choose(choice) }
        return hit != nil
    }

    // MARK: - Mesh

    private func updateMesh() {
        let flat = solver.isSleeping && ripples.isEmpty
        if flat && meshIsFlat { return }
        meshIsFlat = flat

        let columns = SheetSolver.columns
        let rows = SheetSolver.rows
        let n = solver.count
        var positions = [Float](repeating: 0, count: n * 3)
        for i in 0..<n {
            let p = solver.position(i)
            positions[i * 3] = p.x
            positions[i * 3 + 1] = p.y
            positions[i * 3 + 2] = ripples.lift(at: solver.rest[i])
        }

        var normals = [Float](repeating: 0, count: n * 3)
        func point(_ k: Int) -> SIMD3<Float> {
            SIMD3(positions[k * 3], positions[k * 3 + 1], positions[k * 3 + 2])
        }
        for row in 0..<rows {
            for column in 0..<columns {
                let i = row * columns + column
                let l = row * columns + max(column - 1, 0)
                let r = row * columns + min(column + 1, columns - 1)
                let u = max(row - 1, 0) * columns + column
                let d = min(row + 1, rows - 1) * columns + column
                var normal = simd_cross(point(d) - point(u), point(r) - point(l))
                if simd_length(normal) < 1e-8 { normal = SIMD3(0, 0, 1) }
                normal = simd_normalize(normal)
                if normal.z < 0 { normal = -normal }
                normals[i * 3] = normal.x
                normals[i * 3 + 1] = normal.y
                normals[i * 3 + 2] = normal.z
            }
        }

        let geometry = SCNGeometry(sources: [Self.source(positions, semantic: .vertex, count: n),
                                             Self.source(normals, semantic: .normal, count: n), texcoordSource],
                                   elements: [element])
        geometry.materials = [material]
        sheet.geometry = geometry
    }

    private static func source(_ values: [Float], semantic: SCNGeometrySource.Semantic, count: Int) -> SCNGeometrySource {
        let data = values.withUnsafeBufferPointer { Data(buffer: $0) }
        return SCNGeometrySource(data: data, semantic: semantic, vectorCount: count, usesFloatComponents: true,
                                 componentsPerVector: 3, bytesPerComponent: 4, dataOffset: 0, dataStride: 12)
    }

    private static func makeTexcoords() -> SCNGeometrySource {
        var uv: [Float] = []
        for row in 0..<SheetSolver.rows {
            for column in 0..<SheetSolver.columns {
                uv.append(Float(column) / Float(SheetSolver.columns - 1))
                uv.append(Float(row) / Float(SheetSolver.rows - 1))
            }
        }
        let data = uv.withUnsafeBufferPointer { Data(buffer: $0) }
        return SCNGeometrySource(data: data, semantic: .texcoord, vectorCount: uv.count / 2, usesFloatComponents: true,
                                 componentsPerVector: 2, bytesPerComponent: 4, dataOffset: 0, dataStride: 8)
    }

    private static func makeElement() -> SCNGeometryElement {
        var indices: [UInt16] = []
        let columns = SheetSolver.columns
        for row in 0..<(SheetSolver.rows - 1) {
            for column in 0..<(columns - 1) {
                let a = UInt16(row * columns + column)
                let b = a + 1
                let c = a + UInt16(columns)
                let d = c + 1
                indices += [a, c, b, b, c, d]
            }
        }
        return SCNGeometryElement(indices: indices, primitiveType: .triangles)
    }

    // MARK: - Scene

    private func build() {
        scene.background.contents = Self.backdrop()

        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = Double(halfHeight)
        camera.zNear = 0.1
        camera.zFar = 30
        cameraNode.camera = camera
        cameraNode.simdPosition = SIMD3(0, 0, 10)
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 620
        scene.rootNode.addChildNode(ambient)
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 420
        key.simdLook(at: SIMD3(0.35, -0.4, -1), up: SIMD3(0, 1, 0), localFront: SIMD3(0, 0, -1))
        scene.rootNode.addChildNode(key)

        for layer in [canvasMaterial, material] {
            layer.lightingModel = .constant
            layer.isDoubleSided = true
            layer.diffuse.wrapS = .clamp
            layer.diffuse.wrapT = .clamp
            layer.diffuse.mipFilter = .linear
        }

        let canvas = SCNNode(geometry: SCNPlane(width: CGFloat(SheetSolver.size.x), height: CGFloat(SheetSolver.size.y)))
        canvas.geometry?.materials = [canvasMaterial]
        canvas.simdPosition = SIMD3(0, 0, Self.canvasDepth)
        scene.rootNode.addChildNode(canvas)

        material.transparencyMode = .aOne
        material.blendMode = .alpha
        material.writesToDepthBuffer = false
        material.readsFromDepthBuffer = false
        sheet.renderingOrder = 10
        scene.rootNode.addChildNode(sheet)

        let shadow = SCNNode(geometry: SCNPlane(width: CGFloat(SheetSolver.size.x) + 0.3,
                                                height: CGFloat(SheetSolver.size.y) + 0.3))
        let shadowMaterial = SCNMaterial()
        shadowMaterial.lightingModel = .constant
        shadowMaterial.diffuse.contents = UIColor.black
        shadowMaterial.transparency = 0.12
        shadowMaterial.writesToDepthBuffer = false
        shadow.geometry?.materials = [shadowMaterial]
        shadow.simdPosition = SIMD3(0.06, -0.12, Self.canvasDepth - 0.3)
        scene.rootNode.addChildNode(shadow)
    }

    private static func backdrop() -> CGImage? {
        Toybox.image(width: 8, height: 256) { ctx in
            let colors = [CGColor(red: 1, green: 0.96, blue: 0.86, alpha: 1),
                          CGColor(red: 0.88, green: 0.97, blue: 0.84, alpha: 1)] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                            locations: [0, 1]) else { return }
            ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
        }
    }
}
