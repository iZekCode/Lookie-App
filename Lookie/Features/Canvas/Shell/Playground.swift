//
//  Playground.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import QuartzCore
import RealityKit
import SwiftUI
import simd

// The whole canvas toy: the 3D scene, the two hand buddies, wet paint on the easel and the music. Camera hands and touch both steer it.
@MainActor
@Observable
final class Playground {
    var hasDrawing = false
    private(set) var canUndo = false
    private(set) var breakIsDue = false
    private(set) var celebrationIsDue = false
    var settings = CanvasSettings() {
        didSet { apply(settings, was: oldValue) }
    }
    var isAway = false {
        didSet {
            guard isAway, !oldValue else { return }
            handFrame = nil
            input.reset()
            pointer.liftAll()
            guideVoice.stop()
            for slot in strokeBook.activeSlots { finishStroke(slot: slot) }
        }
    }

    private(set) var parade: CelebrationParade?
    var isCelebrating = false {
        didSet {
            guard isCelebrating != oldValue else { return }
            cheerWait = (0..<BrushVoiceDirector.slotCount).map { CelebrationFlight.cheerDelay(slot: $0) }
            if isCelebrating {
                let starts = buddies.map { CelebrationParade.Start(tool: $0.tool, position: $0.toolPosition, sleepiness: 0, size: bigness) }
                    + perches.map { CelebrationParade.Start(tool: $0.tool, position: $0.resident.position.value,
                                                            sleepiness: $0.resident.sleepiness, size: CanvasLayout.characterScale) }
                parade = CelebrationParade(layout: easel.layout, starts: starts)
            } else {
                parade?.startLanding()
                sound?.updateCritters((0..<BrushVoiceDirector.slotCount).map { CritterVoiceCommand(slot: $0, action: .fadeOut) }, dt: 0)
            }
        }
    }

    @ObservationIgnored private var cheerWait: [Float] = []
    @ObservationIgnored let templateID: String?
    @ObservationIgnored let effects: Effects
    @ObservationIgnored let easel: RealityEasel
    @ObservationIgnored let audio = GrooveEngine()
    @ObservationIgnored private let sound: SoundBoard?
    @ObservationIgnored private var brushSteps: [BrushStep] = []
    @ObservationIgnored private var brushVoice = BrushVoiceDirector()
    @ObservationIgnored let pointer = PointerInput()
    @ObservationIgnored private let input = HandInput()
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private let paintLayer: RealityPaintLayer
    @ObservationIgnored private(set) var buddies: [Buddy] = []
    @ObservationIgnored private(set) var perches: [CharacterPerch] = []
    @ObservationIgnored private var lastGurgle: [Int: Double] = [:]
    @ObservationIgnored private var strokeBook = StrokeBook()
    @ObservationIgnored private var undoMemory: [(book: StrokeBook, guide: VoiceGuide?)] = []
    @ObservationIgnored private var outline: TemplateOutline?
    @ObservationIgnored private var voiceGuide: VoiceGuide?
    @ObservationIgnored private let guideVoice = GuideVoice()
    @ObservationIgnored private var clock: Float = 0
    @ObservationIgnored private var energy: Float = 0
    @ObservationIgnored private var recorder = SessionRecorder(mirrored: PoseTracker.mirrored)
    @ObservationIgnored let startedAt: Date
    @ObservationIgnored private var breakClock = BreakClock()
    @ObservationIgnored private var celebrationTimer = CelebrationTimer()
    @ObservationIgnored private(set) var draftID = UUID()
    @ObservationIgnored private let drafts: CanvasDraftShelf?
    @ObservationIgnored private var keepsDraft = true
    @ObservationIgnored private var autosave = AutosaveClock()
    @ObservationIgnored private var savesRunning = 0

    private(set) var handFrame: HandFrame?

    var guideProgress: Float? { voiceGuide?.progress }

    var root: Entity { easel.root }
    var camera: Entity { easel.camera }

    // `lookup` finds the outline behind a template id, child-made ones included. `drafts` is where the unfinished painting is kept, and `resuming` is one to go on with.
    init(templateID: String?, sound: SoundBoard? = nil, pixelsAcross: Int = PaintSimulation.defaultResolution,
         lookup: (String) -> TemplateDesign? = TemplateCatalog.design(id:),
         drafts: CanvasDraftShelf? = nil, resuming opened: OpenedCanvasDraft? = nil) {
        self.templateID = templateID
        self.sound = sound
        self.drafts = drafts
        startedAt = opened?.draft.startedAt ?? Date()
        let paintLayer = RealityPaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize,
                                           z: CanvasLayout.canvasZ + 0.0015, pixelsAcross: pixelsAcross)
        let easel = RealityEasel(paint: paintLayer.entity)
        let effects = Effects { [studio = easel.studio] in studio.light($0) }
        easel.root.addChild(effects.root)
        self.effects = effects
        self.paintLayer = paintLayer
        self.easel = easel
        addBuddies(opened?.draft.tools ?? [])
        addPerches()
        showOutline(for: templateID.flatMap(lookup))
        if let opened { goOn(with: opened) }
        frameDriver.onFrame = { [weak self] dt in self?.step(dt: Float(dt)) }
    }

    func start() {
        audio.start()
        audio.setVolume(settings.effectsVolume)
        sound?.setMusicVolume(settings.musicVolume)
        sound?.setEffectsVolume(settings.effectsVolume)
        guideVoice.setVolume(settings.voiceVolume)
        frameDriver.start()
    }

    func stop() {
        frameDriver.stop()
        guideVoice.stop()
        audio.stop()
        brushVoice.silence()
        sound?.silenceCritters()
        sound?.setMusicVolume(CanvasSettings.defaultMusicVolume)
        sound?.setEffectsVolume(CanvasSettings.defaultEffectsVolume)
    }

    func layout(size: CGSize) {
        easel.fit(size: size)
        placePerches()
    }

    func setBoardVisible(_ visible: Bool) {
        easel.setBoardVisible(visible)
        paintLayer.setOverCamera(!visible)
    }

    private func apply(_ settings: CanvasSettings, was old: CanvasSettings) {
        if settings.musicVolume != old.musicVolume {
            sound?.setMusicVolume(settings.musicVolume)
        }
        if settings.effectsVolume != old.effectsVolume {
            audio.setVolume(settings.effectsVolume)
            sound?.setEffectsVolume(settings.effectsVolume)
        }
        if settings.voiceVolume != old.voiceVolume {
            guideVoice.setVolume(settings.voiceVolume)
        }
        if settings.cameraMode != .overlay { handFrame = nil }
    }

    // Takes back the last stroke (or the two hands' strokes laid together) and puts the canvas and the dotted guide as they were.
    func undoStroke() {
        for slot in strokeBook.activeSlots { finishStroke(slot: slot) }
        guard paintLayer.undo(), let before = undoMemory.popLast() else { return }
        strokeBook = before.book
        voiceGuide = before.guide
        if let guide = voiceGuide { outline?.showProgress(covered: guide.covered, finished: false) }
        audio.play(.pop)
        hasDrawing = !strokeBook.isEmpty
        canUndo = paintLayer.undoCount > 0
        if !hasDrawing { drafts?.discard() }
    }

    func endBreak() {
        breakClock.reset()
        breakIsDue = false
    }

    func restartCanvas() {
        strokeBook.clear()
        drafts?.discard()
        undoMemory.removeAll()
        canUndo = false
        paintLayer.clear()
        voiceGuide = outline.flatMap { VoiceGuide(lines: $0.lines) }
        if let guide = voiceGuide { outline?.showProgress(covered: guide.covered, finished: false) }
        guideVoice.stop()
        audio.play(.pop)
    }

    private func addBuddies(_ tools: [PaintTool]) {
        let starting: [PaintTool] = tools.count == 2 ? tools : [.ladybug, .butterfly]
        for slot in 0..<2 {
            let start = SIMD3<Float>(slot == 0 ? -1.2 : 1.2, -0.9, 0.5)
            let buddy = Buddy(slot: slot, tool: starting[slot], start: start)
            show(buddy.critter)
            buddies.append(buddy)
        }
    }

    private func addPerches() {
        let slots = easel.layout.characterSlots(count: PaintTool.allCases.count)
        for (tool, slot) in zip(PaintTool.allCases, slots) {
            let perch = CharacterPerch(tool: tool, at: SIMD3(slot.x, slot.y, CanvasLayout.characterZ))
            root.addChild(perch.root)
            show(perch.resident)
            perches.append(perch)
        }
    }

    // Hangs a character in the scene, lit by the studio once its model is in.
    private func show(_ critter: RealityCritter) {
        root.addChild(critter.root)
        critter.whenHung = { [studio = easel.studio] model in
            studio.light(model)
            RealityCritter.saturate(model, by: RealityEasel.characterSaturation)
        }
    }

    private func placePerches() {
        let slots = easel.layout.characterSlots(count: perches.count)
        for (perch, slot) in zip(perches, slots) {
            perch.place(at: SIMD3(slot.x, slot.y, CanvasLayout.characterZ))
        }
    }

    private func showOutline(for design: TemplateDesign?) {
        guard let design else { return }
        let outline = TemplateOutline(art: design.art, canvasCenter: SIMD2(0, 0.1), canvasSize: CanvasLayout.canvasSize,
                                      z: CanvasLayout.canvasZ + 0.0008)
        root.addChild(outline.entity)
        self.outline = outline
        voiceGuide = VoiceGuide(lines: outline.lines)
    }

    // MARK: Save

    // Photographs the finished painting into an unsaved draft for the review page. The paint stays on the easel. Nil when nothing is painted yet.
    func finishPainting(now: Date = Date()) -> ReviewDraft? {
        guard !strokeBook.isEmpty else {
            audio.play(.swap)
            return nil
        }
        for slot in strokeBook.activeSlots { finishStroke(slot: slot) }
        guard let photos = paintLayer.withStudioLook({ easel.photoBooth(paint: paintLayer.entity).photos() }) else {
            audio.play(.fizzle)
            return nil
        }
        audio.play(.fanfare)
        for buddy in buddies { buddy.critter.react(.happy, for: 1.2) }
        return ReviewDraft(id: draftID, photos: photos, stats: sessionStats(), templateID: templateID, startedAt: startedAt, endedAt: now)
    }

    // MARK: Draft

    // Puts an unfinished painting back as it was: the paint, what was traced, the movement numbers and the settings.
    private func goOn(with opened: OpenedCanvasDraft) {
        guard paintLayer.resume(opened.paint) else { return }
        let draft = opened.draft
        draftID = draft.id
        strokeBook = StrokeBook(earlierStrokes: draft.strokeCount)
        hasDrawing = true
        recorder = draft.recorder
        settings = draft.settings
        celebrationTimer = CelebrationTimer(shown: draft.celebrated)
        guard let guide = draft.guide else { return }
        voiceGuide?.restore(guide)
        if let voiceGuide { outline?.showProgress(covered: voiceGuide.covered, finished: voiceGuide.isFinished) }
    }

    private var draftNow: CanvasDraft {
        CanvasDraft(id: draftID, templateID: templateID, startedAt: startedAt, strokeCount: strokeBook.count,
                    tools: buddies.map(\.tool), settings: settings, recorder: recorder, guide: voiceGuide?.memory,
                    celebrated: celebrationTimer.shown)
    }

    // Keeps the painting on disk without a sound or a wait: the GPU copies the paint and the rest happens off the main thread. Paint that is on disk already is not written again, only what goes with it.
    func saveDraft() {
        guard let drafts, keepsDraft, !strokeBook.isEmpty else { return }
        let revision = paintLayer.revision
        let draft = draftNow
        let ticket = drafts.takeTicket()
        let time = BackgroundTime()
        if savesRunning == 0, autosave.savedRevision == revision {
            Task {
                await drafts.save(draft, paint: nil, ticket: ticket)
                time.end()
            }
            return
        }
        savesRunning += 1
        autosave.started(revision: revision)
        let copying = paintLayer.copyPaint { [weak self] copy in
            Task(priority: .utility) { @MainActor in
                var saved = false
                if let copy { saved = await drafts.save(draft, paint: copy, ticket: ticket) }
                self?.draftSaveEnded(saved)
                time.end()
            }
        }
        if !copying {
            draftSaveEnded(false)
            time.end()
        }
    }

    private func draftSaveEnded(_ saved: Bool) {
        savesRunning -= 1
        if !saved { autosave.failed() }
    }

    // The painting was saved in the gallery or thrown away, so this canvas must not bring its draft back.
    func dropDraft() {
        keepsDraft = false
        drafts?.discard()
    }

    // The review page saves the painting under the id it had; what is painted after that is a new one.
    func startNextDraft() { draftID = UUID() }

    // MARK: Camera

    func ingest(_ frame: HandFrame) {
        guard !isAway else { return }
        if settings.cameraMode == .overlay { handFrame = frame }
        input.ingest(frame)
    }

    func ingest(_ body: BodyFrame) {
        guard !isAway else { return }
        recorder.record(body: body, at: CACurrentMediaTime())
    }

    func sessionStats() -> SessionStats? {
        guard var stats = recorder.finish() else { return nil }
        stats.pathAccuracy = voiceGuide?.accuracy.score.map(Double.init)
        return stats
    }

    // MARK: Frame loop

    func step(dt rawDT: Float) {
        let dt = FrameTiming.clampedDT(rawDT)
        let now = CACurrentMediaTime()
        clock += dt
        let beatPulse = FrameTiming.beatPulse(beat: audio.beat)

        let hands = HandGain.apply(HandMerge.merge(camera: input.advance(dt: dt, now: now), pointers: pointer.hands(now: now)),
                                   gain: settings.sensitivity)

        var movement: Float = 0
        var recorded: [SessionRecorder.Hand] = []
        for buddy in buddies {
            let hand = hands.first { $0.slot == buddy.slot && $0.tracking }
            let mode = BuddyMode.mode(for: hand?.pose)
            buddy.setMode(mode)
            if mode != .paint { finishStroke(slot: buddy.slot) }

            let size = CanvasLayout.characterScale * settings.characterSize
            let buddyZ = CanvasLayout.buddyZ(painting: mode == .paint, brushSize: size)
            buddy.critter.sizeScale = size
            let target = hand.map { easel.layout.worldPoint($0.position, z: buddyZ) }
                ?? easel.layout.idleTarget(slot: buddy.slot, clock: clock, z: buddyZ)
            buddy.critter.update(dt: dt, target: target, visible: true, painting: mode == .paint && !isCelebrating, beatPulse: beatPulse)
            if isCelebrating { continue }

            movement += min(buddy.toolSpeed, 4) * (hand == nil ? 0 : 1)
            if mode == .paint { paint(with: buddy, now: now) }
            rubPerches(buddy, dt: dt, now: now)
            if let hand, !hand.isPointer {
                recorded.append(SessionRecorder.Hand(slot: hand.slot, pose: hand.pose, painting: mode == .paint,
                                                     canvas: CanvasLayout.canvasUV(buddy.toolPosition)))
            }
        }
        if !isAway {
            recorder.record(hands: recorded, dt: Double(dt))
            if breakClock.advance(by: Double(dt)) { breakIsDue = true }
        }
        speakGuidance(hands: hands, dt: dt)
        updatePerches(dt: dt, beatPulse: beatPulse)
        stepParade(dt: dt, beatPulse: beatPulse)

        paintLayer.update(dt: dt)
        effects.update(dt: dt)
        outline?.update(dt: dt)
        energy = FrameTiming.energy(energy, movement: movement, dt: dt)
        audio.update(energy: energy, now: now)
        let plan = brushVoice.update(steps: isAway ? [] : brushSteps, dt: dt)
        for event in plan.effects { audio.play(event) }
        sound?.updateCritters(plan.voices + cheers(dt: dt), dt: dt)
        brushSteps.removeAll(keepingCapacity: true)

        let drawingExists = !strokeBook.isEmpty
        if drawingExists != hasDrawing { hasDrawing = drawingExists }
        if autosave.advance(by: dt, revision: paintLayer.revision, busy: savesRunning > 0) { saveDraft() }
    }

    private func pan(forX x: Float) -> Float { easel.layout.pan(forX: x) }

    // MARK: Voice guide

    // Feeds both hands to the guide (the tip of each brush, and whether it is painting) and plays what it picks; the dashes light up from the same data.
    private func speakGuidance(hands: [HandState], dt: Float) {
        guard voiceGuide != nil, !isAway else { return }
        guideVoice.advance()
        let inputs = hands.map { hand in
            let tip = buddies.first { $0.slot == hand.slot }?.toolPosition
            let point = tip.map { SIMD2($0.x, $0.y) } ?? { let world = easel.layout.worldPoint(hand.position, z: CanvasLayout.canvasZ); return SIMD2(world.x, world.y) }()
            return GuideHandInput(slot: hand.slot, position: point, tracking: hand.tracking,
                                  painting: hand.tracking && BuddyMode.mode(for: hand.pose) == .paint)
        }
        voiceGuide?.recordAccuracy(hands: zip(hands, inputs).filter { !$0.0.isPointer }.map(\.1))
        let cue = voiceGuide?.update(dt: dt, hands: inputs, speaking: guideVoice.isSpeaking)
        if let guide = voiceGuide { outline?.showProgress(covered: guide.covered, finished: guide.isFinished) }
        if let cue { guideVoice.play(fileNames: cue.clips.map(\.fileName), pan: cue.pan) }
        let finished = voiceGuide?.isFinished ?? false
        if celebrationTimer.update(dt: dt, finished: finished, voiceSpeaking: guideVoice.isSpeaking) {
            celebrationIsDue = true
            sound?.celebrate()
        }
    }

    func celebrationSeen() { celebrationIsDue = false }

    // MARK: Celebration

    private var bigness: Float { CanvasLayout.characterScale * settings.characterSize }

    // Moves the flying twins; while they are on screen the real characters hide, and they come back the moment the twins have landed on them.
    private func stepParade(dt: Float, beatPulse: Float) {
        guard let parade else { return }
        let homes = buddies.map { CelebrationParade.Home(position: $0.toolPosition, sleepiness: 0, size: bigness) }
            + perches.map { CelebrationParade.Home(position: $0.resident.position.value, sleepiness: $0.resident.sleepiness,
                                                   size: CanvasLayout.characterScale) }
        parade.step(dt: dt, beatPulse: beatPulse, homes: homes)
        if parade.hasLanded {
            self.parade = nil
            return
        }
        guard parade.isOnScreen else { return }
        for buddy in buddies { buddy.critter.root.isEnabled = false }
        for perch in perches { perch.resident.root.isEnabled = false }
    }

    // Now and then each character shouts its happy "wiii" or "wohoo", from the side of the screen where it flies.
    private func cheers(dt: Float) -> [CritterVoiceCommand] {
        guard isCelebrating, let parade else { return [] }
        var commands: [CritterVoiceCommand] = []
        for slot in cheerWait.indices {
            cheerWait[slot] -= dt
            guard cheerWait[slot] <= 0, let cheerer = parade.randomCheerer() else { continue }
            let clip = Bool.random() ? CritterClip.pull(for: cheerer.tool) : CritterClip.hello(for: cheerer.tool)
            cheerWait[slot] = max(CelebrationFlight.cheerEvery, clip.seconds) + Float.random(in: 0...0.6)
            commands.append(CritterVoiceCommand(slot: slot, action: .start(clip), rate: CritterClip.baseRate(for: cheerer.tool) * 1.15,
                                                volume: 1, pan: cheerer.pan))
        }
        return commands
    }

    // MARK: Painting

    private func paint(with buddy: Buddy, now: Double) {
        let slot = buddy.slot
        let p3 = buddy.critter.position.value
        let raw = SIMD2(p3.x, p3.y)
        guard let p = CanvasLayout.brushPoint(raw), !isOverShelf(raw) else {
            finishStroke(slot: slot)
            return
        }

        if strokeBook.activeSlots.isEmpty { rememberForUndo() }
        let from = strokeBook.stampStart(slot: slot, at: p)
        let radius = CanvasLayout.strokeRadius * settings.characterSize
        let dabs = buddy.tool.dabs(from: from, to: p, radius: radius, speed: buddy.critter.speed)
            + buddy.critter.holdDabs(at: p, radius: radius)
        lay(dabs, color: Paint.pigment(buddy.colorIndex),
            seed: Float(slot) * 13.7 + Float(strokeBook.count) * 2.3, brush: buddy.critter.kind)
        strokeBook.stamped(slot: slot, at: p)
        brushSteps.append(BrushStep(slot: slot, from: from, to: p, pan: pan(forX: p.x), tool: buddy.tool))
        switch strokeBook.paint(slot: slot, at: p, now: now, color: buddy.color, brush: buddy.critter.kind,
                                spacing: CanvasLayout.strokeRadius * 0.6) {
        case .started:
            buddy.critter.gulp()
        case .blip, nil:
            break
        }
    }

    private func rememberForUndo() {
        guard paintLayer.saveUndoPoint() else { return }
        undoMemory.append((strokeBook, voiceGuide))
        canUndo = true
    }

    private func isOverShelf(_ p: SIMD2<Float>) -> Bool {
        perches.contains { CanvasLayout.touches(p, characterAt: $0.position) }
    }

    private func lay(_ dabs: [BrushDab], color: SIMD3<Float>, seed: Float, brush: CritterKind) {
        for (k, dab) in dabs.enumerated() {
            paintLayer.stamp(from: dab.from, to: dab.to, radius: dab.radius, color: color, speed: dab.speed,
                             seed: seed + Float(k) * 5.1, style: dab.style, drag: dab.drag)
        }
    }

    private func finishStroke(slot: Int) {
        if strokeBook.finish(slot: slot), slot < buddies.count {
            buddies[slot].critter.react(.happy, for: 0.7)
        }
    }

    // MARK: Sleeping characters

    private func updatePerches(dt: Float, beatPulse: Float) {
        let rubs = buddies.map { (target: $0.rubbingTool, amount: $0.rubAmount) }
        for perch in perches {
            let progress = CharacterRub.progress(of: perch.tool, rubs: rubs)
            let spot = SIMD2(perch.position.x, perch.position.y)
            let nearest = buddies.map { simd_distance(SIMD2($0.toolPosition.x, $0.toolPosition.y), spot) }.min() ?? .infinity
            perch.update(dt: dt, beatPulse: beatPulse, rubProgress: min(progress, 1), buddyDistance: nearest)
        }
    }

    // Rub a buddy over a sleeping character and the buddy turns into that character, colour and all.
    private func rubPerches(_ buddy: Buddy, dt: Float, now: Double) {
        let p = buddy.toolPosition
        let rubber = CharacterRub.Rubber(idle: buddy.mode == .idle, position: SIMD2(p.x, p.y), tool: buddy.tool,
                                         speed: buddy.critter.speed)
        let step = CharacterRub.step(target: buddy.rubbingTool, amount: buddy.rubAmount, rubber: rubber,
                                     perches: perches.map { CharacterRub.Perch(tool: $0.tool, position: $0.position) },
                                     dt: dt)
        buddy.rubbingTool = step.target
        buddy.rubAmount = step.amount
        guard let perch = step.perch else { return }
        if step.started { bounce(perch.tool, 0.6) }
        let sound = pan(forX: perch.position.x)
        if now - (lastGurgle[buddy.slot] ?? 0) > 0.11 {
            lastGurgle[buddy.slot] = now
            audio.play(.gurgle, a: step.progress, pan: sound)
        }
        guard step.picked else { return }
        bounce(perch.tool, 1.5)
        finishStroke(slot: buddy.slot)
        if let old = buddy.equip(perch.tool) {
            old.root.removeFromParent()
            show(buddy.critter)
        }
        effects.colorSplash(at: perch.position + SIMD3(0, 0.15, 0.1), color: perch.tool.color)
        audio.play(.pick, a: Float(perch.tool.colorIndex), pan: sound)
    }

    private func bounce(_ tool: PaintTool, _ strength: Float) {
        perches.first { $0.tool == tool }?.bounce(strength)
    }
}
