//
//  ReviewStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Observation
import QuartzCore
import UIKit
import simd

// The review page's brain: the bare canvas stays still while the paint, on a springy see-through sheet, is held and let go; it also reads the hover-and-hold buttons and saves.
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
    @ObservationIgnored let sheetScene: ReviewSheetScene
    @ObservationIgnored let solver = SheetSolver()
    @ObservationIgnored let gestures = SheetGestures()
    @ObservationIgnored private let saver: ReviewSaver?
    @ObservationIgnored private let audio: GrooveEngine?
    @ObservationIgnored private let hands = HandInput()
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private var ripples = SheetRipples()
    @ObservationIgnored private var elastic = ElasticSounder()
    @ObservationIgnored private var aspect: Float = 16 / 10
    @ObservationIgnored private var halfHeight: Float = 3
    @ObservationIgnored private var viewport = CGRect(x: 0, y: 0, width: 1, height: 1)
    @ObservationIgnored private var pointerVelocity = SIMD2<Float>.zero
    @ObservationIgnored private var pointerTime: Double = 0
    @ObservationIgnored private var meshIsFlat = false
    @ObservationIgnored private var hover = HoverDwell()
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    static let canvasDepth: Float = -0.3

    // A page that only shows a saved painting has no saver, and so nothing to save.
    init(draft: ReviewDraft, saver: ReviewSaver?, audio: GrooveEngine? = nil) {
        self.draft = draft
        self.saver = saver
        self.audio = audio
        sheetScene = ReviewSheetScene(canvas: draft.photos.canvas, paint: draft.photos.paint)
        sheetScene.layout(halfHeight: halfHeight, aspect: aspect)
        hover.requireRelease()
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: Float(dt)) }
        updateMesh()
    }

    func start() {
        frameDriver.start()
    }

    func stop() {
        frameDriver.stop()
        hands.reset()
        pointer = nil
        gestures.reset(solver: solver)
        elastic.reset()
        cursors = []
        dwell = nil
    }

    func ingest(_ frame: HandFrame) { hands.ingest(frame) }

    // Takes a choice from a touch or a finished hover-and-hold; the first one wins and later ones do nothing.
    func choose(_ choice: ReviewChoice) {
        guard flow.canChoose else { return }
        let startsSave = flow.choose(choice)
        audio?.play(.honk)
        if startsSave {
            saveTask = Task { await save() }
        } else if case .finished(let outcome) = flow.step {
            onFinish?(outcome)
        }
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

    func layout(size: CGSize, viewport: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)) {
        guard size.width > 0, size.height > 0, viewport.width > 0, viewport.height > 0 else { return }
        self.viewport = viewport
        aspect = Float(size.width / size.height)
        let sheet = SheetSolver.size
        halfHeight = min(sheet.y * 0.5, sheet.x * 0.5 / aspect)
        sheetScene.layout(halfHeight: halfHeight, aspect: aspect)
    }

    func sheetPoint(fromView uv: SIMD2<Float>) -> SIMD2<Float> {
        let local = (uv - SIMD2(Float(viewport.minX), Float(viewport.minY))) / viewportSize
        return SIMD2((local.x - 0.5) * 2 * halfHeight * aspect, (0.5 - local.y) * 2 * halfHeight)
    }

    private var viewportSize: SIMD2<Float> { SIMD2(Float(viewport.width), Float(viewport.height)) }

    private var viewToSheetScale: SIMD2<Float> { SIMD2(2 * halfHeight * aspect, -2 * halfHeight) / viewportSize }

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

        let hovering = updateDwell(states, dt: Double(dt))
        if hovering { sheetHands.removeAll { $0.slot < 2 && $0.pose != .fist } }

        for event in gestures.update(hands: sheetHands, dt: dt, solver: solver) { react(to: event) }
        solver.step(Double(dt))
        playElasticSounds(hands: sheetHands, dt: dt)
        ripples.advance(dt: dt)
        updateMesh()
        sheetScene.redraw()

        let next = states.filter(\.tracking).map { Cursor(slot: $0.slot, position: $0.position, fist: $0.pose == .fist) }
        if next != cursors { cursors = next }
    }

    private func playElasticSounds(hands: [SheetHand], dt: Float) {
        let pulling = gestures.state == .grabbing || gestures.state == .stretching
        let fists = hands.filter { $0.tracking && $0.pose == .fist }
        let middle = fists.isEmpty ? 0 : fists.reduce(0) { $0 + $1.position.x } / Float(fists.count)
        let handSpeed = fists.isEmpty ? 0 : fists.reduce(0) { $0 + simd_length($1.velocity) } / Float(fists.count)
        for event in elastic.update(pulling: pulling, stretch: solver.maxDisplacement, pan: pan(ofX: middle), dt: dt, handSpeed: handSpeed) {
            audio?.play(event)
        }
    }

    private func pan(of point: SIMD2<Float>) -> Float { pan(ofX: point.x) }

    private func pan(ofX x: Float) -> Float { min(max(x / (halfHeight * aspect), -1), 1) * 0.6 }

    private func react(to event: SheetGestures.Event) {
        switch event {
        case .grabbed(let p):
            ripples.add(at: p, strength: 0.25)
            audio?.play(SfxEvent(kind: .squish, a: 0.5, b: pan(of: p)))
        case .released(let p):
            ripples.add(at: p, strength: 0.6)
        case let .pushed(p, strength):
            ripples.add(at: p, strength: strength)
            audio?.play(SfxEvent(kind: .squish, a: 0.15 + 0.5 * strength, b: pan(of: p)))
        case .stretchStarted:
            break
        case .stretchEnded(let p):
            ripples.add(at: p, strength: 0.5)
        }
    }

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
        sheetScene.update { i in
            let p = solver.position(i)
            return SIMD3(p.x, p.y, ripples.lift(at: solver.rest[i]))
        }
    }
}
