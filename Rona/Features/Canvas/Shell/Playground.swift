//
//  Playground.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import QuartzCore
import SceneKit
import SwiftUI
import simd

// The whole canvas toy: the 3D scene, the two hand buddies, wet paint on the easel and the music. Camera hands and touch both steer it.
@Observable
final class Playground {
    var hasDrawing = false
    var isAway = false {
        didSet {
            guard isAway, !oldValue else { return }
            input.reset()
            pointer.lift()
            for slot in strokeBook.activeSlots { finishStroke(slot: slot) }
        }
    }

    @ObservationIgnored let templateID: String?
    @ObservationIgnored let effects: Effects
    @ObservationIgnored let easel: EaselScene
    @ObservationIgnored let audio = GrooveEngine()
    @ObservationIgnored let pointer = PointerInput()
    @ObservationIgnored private let input = HandInput()
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private let paintLayer: PaintLayer
    @ObservationIgnored private(set) var buddies: [Buddy] = []
    @ObservationIgnored private var strokeBook = StrokeBook()
    @ObservationIgnored private var outline: TemplateOutline?
    @ObservationIgnored private var lastHoldSound: Double = 0
    @ObservationIgnored private var lastPourSound: Double = 0
    @ObservationIgnored private var clock: Float = 0
    @ObservationIgnored private var energy: Float = 0

    var scene: SCNScene { effects.scene }
    var cameraNode: SCNNode { easel.cameraNode }

    // pixelsAcross is the paint resolution; the performance gate (C4) decides the value per iPad.
    init(templateID: String?, pixelsAcross: Int = PaintLayer.defaultResolution) {
        self.templateID = templateID
        let effects = Effects(scene: SCNScene())
        let paintLayer = PaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize,
                                    z: CanvasLayout.canvasZ + 0.0015, pixelsAcross: pixelsAcross)
        self.effects = effects
        self.paintLayer = paintLayer
        easel = EaselScene(scene: effects.scene, paint: paintLayer.node)
        addBuddies()
        showOutline(for: templateID)
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: Float(dt)) }
    }

    func start() {
        audio.start()
        frameDriver.start()
    }

    func stop() {
        frameDriver.stop()
        audio.stop()
    }

    // Fills any window shape with canvas.
    func layout(size: CGSize) { easel.fit(size: size) }

    private func addBuddies() {
        let starting: [PaintTool] = [.ladybug, .butterfly]
        for slot in 0..<2 {
            let start = SIMD3<Float>(slot == 0 ? -1.2 : 1.2, -0.9, 0.5)
            let buddy = Buddy(slot: slot, tool: starting[slot], start: start)
            scene.rootNode.addChildNode(buddy.critter.root)
            buddies.append(buddy)
        }
    }

    private func showOutline(for templateID: String?) {
        guard let templateID, let design = TemplateCatalog.design(id: templateID) else { return }
        let outline = TemplateOutline(art: design.art, canvasCenter: SIMD2(0, 0.1), canvasSize: CanvasLayout.canvasSize,
                                      z: CanvasLayout.canvasZ + 0.0008)
        scene.rootNode.addChildNode(outline.node)
        self.outline = outline
    }

    // MARK: Frame loop

    private func tick(dt rawDT: Float) {
        let dt = FrameTiming.clampedDT(rawDT)
        let now = CACurrentMediaTime()
        clock += dt
        let beatPulse = FrameTiming.beatPulse(beat: audio.beat)

        let hands = HandMerge.merge(camera: input.advance(dt: dt, now: now), pointer: pointer.hand(now: now))

        var movement: Float = 0
        for buddy in buddies {
            let hand = hands.first { $0.slot == buddy.slot && $0.tracking }
            let mode = BuddyMode.mode(for: hand?.pose)
            buddy.setMode(mode)
            if mode != .paint { finishStroke(slot: buddy.slot) }

            let size = CanvasLayout.characterScale
            let buddyZ = CanvasLayout.buddyZ(painting: mode == .paint, brushSize: size)
            buddy.critter.sizeScale = size
            let target = hand.map { easel.layout.worldPoint($0.position, z: buddyZ) }
                ?? easel.layout.idleTarget(slot: buddy.slot, clock: clock, z: buddyZ)
            buddy.critter.update(dt: dt, target: target, visible: true, painting: mode == .paint, beatPulse: beatPulse)

            movement += min(buddy.toolSpeed, 4) * (hand == nil ? 0 : 1)
            if mode == .paint { paint(with: buddy, now: now) }
        }

        paintLayer.update(dt: dt)
        effects.update(dt: dt)
        energy = FrameTiming.energy(energy, movement: movement, dt: dt)
        audio.update(energy: energy, now: now)

        let drawingExists = !strokeBook.isEmpty
        if drawingExists != hasDrawing { hasDrawing = drawingExists }
    }

    private func pan(forX x: Float) -> Float { easel.layout.pan(forX: x) }

    // MARK: Painting

    private func paint(with buddy: Buddy, now: Double) {
        let slot = buddy.slot
        let p3 = buddy.critter.position.value
        let raw = SIMD2(p3.x, p3.y)
        guard let p = CanvasLayout.brushPoint(raw), !isOverShelf(raw) else {
            finishStroke(slot: slot)
            return
        }

        let from = strokeBook.stampStart(slot: slot, at: p)
        let radius = CanvasLayout.strokeRadius * (buddy.tool == .ladybug ? 1 : settingsSize)
        let dabs = buddy.tool == .ladybug
            ? buddy.critter.dabs(from: from, to: p, radius: CanvasLayout.strokeRadius, speed: buddy.critter.speed)
            : buddy.tool.dabs(from: from, to: p, radius: radius, speed: buddy.critter.speed)
        lay(dabs, color: buddy.color, ncaModel: buddy.colorIndex,
            seed: Float(slot) * 13.7 + Float(strokeBook.count) * 2.3)
        strokeBook.stamped(slot: slot, at: p)
        if let hold = buddy.critter.holdProgress {
            if now - lastHoldSound > 0.45 {
                lastHoldSound = now
                audio.play(.ooze, a: hold, pan: pan(forX: p.x))
            }
            if now - lastPourSound > 0.1 {
                lastPourSound = now
                audio.play(.pour, a: hold, pan: pan(forX: p.x))
            }
        }
        switch strokeBook.paint(slot: slot, at: p, now: now, color: buddy.color, brush: buddy.critter.kind,
                                spacing: CanvasLayout.strokeRadius * 0.6) {
        case .started:
            buddy.critter.gulp()
            audio.play(.blip, a: CanvasLayout.blipHeight(p), pan: pan(forX: p.x))
        case .blip:
            audio.play(.blip, a: CanvasLayout.blipHeight(p), pan: pan(forX: p.x))
        case nil:
            break
        }
    }

    private var settingsSize: Float { 1 }

    private func isOverShelf(_ p: SIMD2<Float>) -> Bool { false }

    private func lay(_ dabs: [BrushDab], color: SIMD3<Float>, ncaModel: Int, seed: Float) {
        for (k, dab) in dabs.enumerated() {
            paintLayer.stamp(from: dab.from, to: dab.to, radius: dab.radius, color: color, speed: dab.speed,
                             seed: seed + Float(k) * 5.1, style: dab.style, drag: dab.drag, strokeSeed: seed,
                             ncaModel: ncaModel)
        }
    }

    private func finishStroke(slot: Int) {
        if strokeBook.finish(slot: slot), slot < buddies.count {
            buddies[slot].critter.react(.happy, for: 0.7)
        }
    }
}
