//
//  BrushVoiceDirector.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

import Foundation

// Decides which sounds the two brush animals and their paint make, and when: a spurt of paint with the animal's recorded hello right after it, a long "wiii" whenever the hand speeds up or slows down a lot (it plays faster and higher the faster the hand goes), a soft stream while the hand moves, now and then a bubble, and gluk gluk of ink when the brush is held still for a while. It keeps the sounds sparse so a long painting stays pleasant.
nonisolated struct BrushVoiceDirector: Sendable {
    static let slotCount = 2
    static let voiceCooldown: Float = 0.6
    static let liftVoiceCooldown: Float = 1.5
    static let liftVoiceLength: Float = 2.5
    static let liftDropLength: Float = 1
    static let chatLevel: Float = 0.35
    static let swoopCooldown: Float = 0.9
    static let changeLevel: Float = 0.2
    static let baselineSeconds: Float = 0.35
    static let stillLevel: Float = 0.15
    static let holdDelay: Float = 0.5
    static let holdGrowth: Float = 3

    private struct Hand: Sendable {
        var motion = BrushMotion()
        var tool = PaintTool.ladybug
        var pan: Float = 0
        var sinceVoice: Float = 10
        var sinceFlow: Float = 10
        var untilDrop: Float = 0.5
        var untilChat: Float = 4
        var baseline: Float = 0
        var holdTime: Float = 0
        var sinceInk: Float = 10
        var untilGluk: Float = 0
        var voiceLeft: Float = 0
    }

    private var hands = [Hand](repeating: Hand(), count: BrushVoiceDirector.slotCount)
    private var noise = NoiseSource()

    // Call every frame with the steps painted this frame (none when nothing was painted); returns the sounds to play now.
    mutating func update(steps: [BrushStep], dt: Float) -> BrushSoundPlan {
        var plan = BrushSoundPlan()
        for slot in 0..<Self.slotCount {
            let step = steps.first { $0.slot == slot }
            if let step {
                hands[slot].tool = step.tool
                hands[slot].pan = step.pan
            }
            let reading = hands[slot].motion.update(step: step.map { ($0.from, $0.to) }, dt: dt)
            advance(slot, reading: reading, painting: step != nil, dt: dt, into: &plan)
        }
        return plan
    }

    // Forgets every stroke straight away (leaving the canvas).
    mutating func silence() {
        hands = [Hand](repeating: Hand(), count: Self.slotCount)
    }

    private mutating func advance(_ slot: Int, reading: BrushReading, painting: Bool, dt: Float, into plan: inout BrushSoundPlan) {
        hands[slot].sinceVoice += dt
        hands[slot].sinceFlow += dt
        let pan = hands[slot].pan
        let animal = Float(hands[slot].tool.rawValue)

        if reading.began {
            plan.effects.append(SfxEvent(kind: .spurt, a: 0.5, b: pan))
            if hands[slot].sinceVoice >= Self.voiceCooldown {
                startVoice(slot, clip: CritterClip.hello(for: hands[slot].tool), level: reading.level, into: &plan)
            }
            hands[slot].sinceFlow = 0
            hands[slot].baseline = reading.level
            hands[slot].holdTime = 0
            hands[slot].untilDrop = 0.4 + random01() * 0.6
            hands[slot].untilChat = 3 + random01() * 2
        } else if reading.ended {
            fadeVoice(slot, into: &plan)
            if reading.strokeLength > Self.liftDropLength {
                plan.effects.append(SfxEvent(kind: .drop, a: random01(), b: pan, c: 1))
            }
            if reading.strokeLength > Self.liftVoiceLength, hands[slot].sinceVoice >= Self.liftVoiceCooldown {
                plan.effects.append(SfxEvent(kind: .critter, a: animal, b: pan, c: 2))
                hands[slot].sinceVoice = 0
            }
        } else if hands[slot].motion.isDown {
            if reading.level >= Self.stillLevel {
                moving(slot, reading: reading, painting: painting, dt: dt, animal: animal, pan: pan, into: &plan)
            } else {
                holding(slot, dt: dt, animal: animal, pan: pan, into: &plan)
            }
        }
    }

    private mutating func moving(_ slot: Int, reading: BrushReading, painting: Bool, dt: Float, animal: Float, pan: Float, into plan: inout BrushSoundPlan) {
        hands[slot].holdTime = 0
        let interval = 0.16 - 0.08 * reading.level
        if hands[slot].sinceFlow >= interval {
            hands[slot].sinceFlow = 0
            plan.effects.append(SfxEvent(kind: .flow, a: reading.level, b: pan))
        }
        hands[slot].untilDrop -= dt * (0.5 + reading.level)
        if hands[slot].untilDrop <= 0 {
            hands[slot].untilDrop = 0.45 + random01() * 0.7
            plan.effects.append(SfxEvent(kind: .drop, a: random01(), b: pan, c: 0))
        }
        let change = reading.level - hands[slot].baseline
        followBaseline(slot, to: reading.level, dt: dt)
        if painting, abs(change) >= Self.changeLevel, hands[slot].sinceVoice >= Self.swoopCooldown, change > 0 || hands[slot].voiceLeft <= 0 {
            hands[slot].baseline = reading.level
            hands[slot].untilChat = 4 + random01() * 3
            startVoice(slot, clip: CritterClip.pull(for: hands[slot].tool), level: reading.level, into: &plan)
        }
        steerVoice(slot, level: reading.level, dt: dt, into: &plan)
        hands[slot].untilChat -= dt
        if hands[slot].untilChat <= 0, hands[slot].voiceLeft <= 0, reading.level > Self.chatLevel, hands[slot].sinceVoice >= Self.voiceCooldown {
            hands[slot].untilChat = 4 + random01() * 3
            hands[slot].sinceVoice = 0
            plan.effects.append(SfxEvent(kind: .critter, a: animal, b: pan, c: 1))
        }
    }

    private mutating func holding(_ slot: Int, dt: Float, animal: Float, pan: Float, into plan: inout BrushSoundPlan) {
        if hands[slot].voiceLeft > 0 { fadeVoice(slot, into: &plan) }
        followBaseline(slot, to: 0, dt: dt)
        let before = hands[slot].holdTime
        hands[slot].holdTime += dt
        guard hands[slot].holdTime > Self.holdDelay else { return }
        if before <= Self.holdDelay {
            plan.effects.append(SfxEvent(kind: .drop, a: 0, b: pan, c: 2))
            hands[slot].sinceInk = 0
            hands[slot].untilGluk = 0.1
        }
        hands[slot].untilGluk -= dt
        if hands[slot].untilGluk <= 0 {
            hands[slot].untilGluk = 0.28 + random01() * 0.22
            plan.effects.append(SfxEvent(kind: .gluk, a: min((hands[slot].holdTime - Self.holdDelay) / Self.holdGrowth, 1), b: pan, c: random01()))
        }
        hands[slot].sinceInk += dt
        if hands[slot].sinceInk >= 0.1 {
            hands[slot].sinceInk = 0
            let held = min((hands[slot].holdTime - Self.holdDelay) / Self.holdGrowth, 1)
            plan.effects.append(SfxEvent(kind: .inkFlow, a: held, b: pan))
        }
    }

    // The mapping from how fast the hand goes to how fast and high the voice plays: a slow hand drawls, a fast one squeals.
    static func voiceRate(level: Float, tool: PaintTool) -> Float {
        CritterClip.baseRate(for: tool) * (0.75 + level)
    }

    // The calm speed the hand has been going at lately; a jump away from it, up or down, is what wakes the animal's voice.
    private mutating func followBaseline(_ slot: Int, to level: Float, dt: Float) {
        hands[slot].baseline += (level - hands[slot].baseline) * (1 - exp(-dt / Self.baselineSeconds))
    }

    private mutating func startVoice(_ slot: Int, clip: CritterClip, level: Float, into plan: inout BrushSoundPlan) {
        let rate = Self.voiceRate(level: level, tool: hands[slot].tool)
        plan.voices.append(CritterVoiceCommand(slot: slot, action: .start(clip), rate: rate, volume: 0.55 + 0.45 * level, pan: hands[slot].pan))
        hands[slot].voiceLeft = clip.seconds / rate
        hands[slot].sinceVoice = 0
    }

    private mutating func steerVoice(_ slot: Int, level: Float, dt: Float, into plan: inout BrushSoundPlan) {
        guard hands[slot].voiceLeft > 0 else { return }
        let rate = Self.voiceRate(level: level, tool: hands[slot].tool)
        hands[slot].voiceLeft -= dt * rate
        plan.voices.append(CritterVoiceCommand(slot: slot, action: .steer, rate: rate, volume: 0.55 + 0.45 * level, pan: hands[slot].pan))
    }

    private mutating func fadeVoice(_ slot: Int, into plan: inout BrushSoundPlan) {
        guard hands[slot].voiceLeft > 0 else { return }
        hands[slot].voiceLeft = 0
        plan.voices.append(CritterVoiceCommand(slot: slot, action: .fadeOut))
    }

    private mutating func random01() -> Float { (noise.next() + 1) / 2 }
}
