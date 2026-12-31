//
//  BrushVoiceDirectorTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 16/11/26.
//

import Testing
import simd
@testable import Lookie

struct BrushVoiceDirectorTests {
    private let dt: Float = 1.0 / 60

    private func stroke(_ director: inout BrushVoiceDirector, tool: PaintTool = .ladybug, slot: Int = 0, speed: Float = 2,
                        seconds: Float, from x: Float = 0) -> BrushSoundPlan {
        var all = BrushSoundPlan()
        var position = x
        for _ in 0..<Int(seconds / dt) {
            let next = position + speed * dt
            let plan = director.update(steps: [BrushStep(slot: slot, from: SIMD2(position, 0), to: SIMD2(next, 0), pan: 0, tool: tool)], dt: dt)
            all.effects += plan.effects
            all.voices += plan.voices
            position = next
        }
        return all
    }

    private func lift(_ director: inout BrushVoiceDirector, seconds: Float = 0.5) -> BrushSoundPlan {
        var all = BrushSoundPlan()
        for _ in 0..<Int(seconds / dt) {
            let plan = director.update(steps: [], dt: dt)
            all.effects += plan.effects
            all.voices += plan.voices
        }
        return all
    }

    private func count(_ kind: Sfx, in plan: BrushSoundPlan) -> Int { plan.effects.filter { $0.kind == kind }.count }

    private func starts(in plan: BrushSoundPlan) -> [CritterClip] {
        plan.voices.compactMap { if case .start(let clip) = $0.action { clip } else { nil } }
    }

    @Test func aNewStrokeSpurtsPaintAndTheAnimalSaysItsRecordedHello() {
        var director = BrushVoiceDirector()
        let plan = stroke(&director, tool: .butterfly, seconds: 0.1)
        #expect(count(.spurt, in: plan) == 1)
        #expect(starts(in: plan) == [CritterClip.hello(for: .butterfly)])
        #expect(plan.effects.first?.kind == .spurt)
    }

    @Test func theFrogOnlyUsesItsVoice() {
        var director = BrushVoiceDirector()
        let wiping = stroke(&director, tool: .frog, seconds: 6)
        let holding = stroke(&director, tool: .frog, speed: 0, seconds: 2)
        let after = lift(&director)
        #expect(starts(in: wiping).first == CritterClip.hello(for: .frog))
        #expect(wiping.effects.isEmpty && holding.effects.isEmpty && after.effects.isEmpty)
    }

    @Test func aMovingBrushLaysASoftStreamAndAStillOneMakesNone() {
        var moving = BrushVoiceDirector()
        #expect(count(.flow, in: stroke(&moving, seconds: 2)) > 8)
        var still = BrushVoiceDirector()
        #expect(count(.flow, in: stroke(&still, speed: 0, seconds: 2)) == 0)
    }

    @Test func theSoundsStaySparseEnoughToStayPleasant() {
        var director = BrushVoiceDirector()
        let plan = stroke(&director, speed: 4, seconds: 10)
        #expect(count(.flow, in: plan) < 140)
        #expect(count(.drop, in: plan) < 30)
        #expect(count(.critter, in: plan) + starts(in: plan).count <= 5)
        #expect(count(.gluk, in: plan) == 0)
    }

    @Test func aFasterHandMakesTheVoiceFasterAndLouder() {
        func steered(speed: Float) -> CritterVoiceCommand? {
            var director = BrushVoiceDirector()
            return stroke(&director, tool: .bee, speed: speed, seconds: 0.2).voices.last { $0.action == .steer }
        }
        let slow = steered(speed: 0.6)
        let fast = steered(speed: 4)
        #expect(slow != nil && fast != nil)
        #expect(fast!.rate > slow!.rate + 0.3)
        #expect(fast!.volume > slow!.volume)
    }

    @Test func eachAnimalSpeaksAtItsOwnPace() {
        #expect(BrushVoiceDirector.voiceRate(level: 0.5, tool: .bee) > BrushVoiceDirector.voiceRate(level: 0.5, tool: .snail))
    }

    @Test func quickRepeatedStrokesDoNotMakeTheAnimalSpeakEveryTime() {
        var director = BrushVoiceDirector()
        var spurts = 0
        var voices = 0
        for _ in 0..<4 {
            let a = stroke(&director, seconds: 0.15)
            let b = lift(&director, seconds: 0.12)
            spurts += count(.spurt, in: a) + count(.spurt, in: b)
            voices += starts(in: a).count + starts(in: b).count
        }
        #expect(spurts == 4)
        #expect(voices < 4)
    }

    @Test func aLongStrokeEndsWithADropAndAGoodbyeButADabDoesNot() {
        var long = BrushVoiceDirector()
        _ = stroke(&long, speed: 3, seconds: 2)
        let after = lift(&long)
        #expect(after.effects.contains { $0.kind == .drop && $0.c == 1 })
        #expect(after.effects.contains { $0.kind == .critter && $0.c == 2 })
        var dab = BrushVoiceDirector()
        _ = stroke(&dab, speed: 1, seconds: 0.15)
        #expect(lift(&dab).effects.isEmpty)
    }

    @Test func pullingFastAfterBeingStillStartsTheLongVoiceAndHoldingFadesItOut() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, speed: 3, seconds: 1)
        _ = stroke(&director, speed: 0.01, seconds: 1.3)
        let pulled = stroke(&director, tool: .ladybug, speed: 4, seconds: 0.3)
        #expect(starts(in: pulled) == [CritterClip.pull(for: .ladybug)])
        let slowed = stroke(&director, speed: 0.01, seconds: 0.5)
        #expect(slowed.voices.contains { $0.action == .fadeOut })
    }

    @Test func speedingUpALotOrSlowingDownALotWhileMovingWakesTheVoiceButASteadySpeedDoesNot() {
        var steady = BrushVoiceDirector()
        _ = stroke(&steady, speed: 1.5, seconds: 0.1)
        #expect(starts(in: stroke(&steady, speed: 1.5, seconds: 3)).isEmpty)

        var faster = BrushVoiceDirector()
        _ = stroke(&faster, speed: 1.5, seconds: 1.5)
        #expect(starts(in: stroke(&faster, speed: 4.5, seconds: 0.5)) == [CritterClip.pull(for: .ladybug)])

        var slower = BrushVoiceDirector()
        _ = stroke(&slower, speed: 4.5, seconds: 1.5)
        #expect(starts(in: stroke(&slower, speed: 1.2, seconds: 0.5)) == [CritterClip.pull(for: .ladybug)])
    }

    @Test func aHandGoingAroundWithChangingSpeedKeepsTriggeringButNotMoreOftenThanTheCooldown() {
        var director = BrushVoiceDirector()
        var plan = BrushSoundPlan()
        var angle: Float = 0
        for frame in 0..<(60 * 10) {
            let speed: Float = 2.5 + 2 * sin(Float(frame) / 60 * 2 * .pi / 1.5)
            let from = SIMD2<Float>(cos(angle), sin(angle))
            angle += speed * dt
            let step = BrushStep(slot: 0, from: from, to: SIMD2(cos(angle), sin(angle)), pan: 0, tool: .butterfly)
            let next = director.update(steps: [step], dt: dt)
            plan.effects += next.effects
            plan.voices += next.voices
        }
        let voices = starts(in: plan).count
        #expect(voices >= 3 && voices <= 12)
    }

    @Test func liftingTheBrushNeverWakesANewVoice() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, speed: 4, seconds: 3)
        #expect(starts(in: lift(&director)).isEmpty)
    }

    @Test func liftingTheBrushFadesTheVoiceOut() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, tool: .butterfly, speed: 3, seconds: 0.1)
        #expect(lift(&director, seconds: 0.3).voices.contains { $0.action == .fadeOut })
    }

    @Test func holdingTheBrushStillLetsInkGlukAfterABloopAndStopsWhenItMoves() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, speed: 0, seconds: 0.4)
        let held = stroke(&director, speed: 0, seconds: 3)
        #expect(held.effects.filter { $0.kind == .drop && $0.c == 2 }.count == 1)
        #expect(count(.inkFlow, in: held) > 15)
        let glukken = count(.gluk, in: held)
        #expect(glukken >= 5 && glukken <= 14)
        let moved = stroke(&director, speed: 2, seconds: 0.5)
        #expect(count(.inkFlow, in: moved) == 0 && count(.gluk, in: moved) == 0)
    }

    @Test func theTwoHandsKeepTheirOwnAnimals() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, tool: .snail, slot: 0, seconds: 0.05)
        let plan = stroke(&director, tool: .butterfly, slot: 1, seconds: 0.05)
        #expect(plan.voices.contains { $0.slot == 1 && $0.action == .start(CritterClip.hello(for: .butterfly)) })
    }

    @Test func silenceForgetsTheStroke() {
        var director = BrushVoiceDirector()
        _ = stroke(&director, seconds: 1)
        director.silence()
        let after = lift(&director)
        #expect(after.effects.isEmpty && after.voices.isEmpty)
    }
}
