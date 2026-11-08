//
//  CritterTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Rona

@MainActor
struct CritterTests {
    private func makeCritter(withFace: Bool = true) -> Critter {
        let critter = Critter(kind: .ladybug, color: Paint.colors[0], at: .zero)
        if withFace {
            critter.addFace(eyes: [.init(position: SIMD3(-0.1, 0.1, 0.3), yaw: 0, browSign: 1),
                                   .init(position: SIMD3(0.1, 0.1, 0.3), yaw: 0, browSign: -1)],
                            eyeRadius: 0.05, mouth: SIMD3(0, -0.05, 0.3), mouthRadius: 0.03,
                            cheeks: [SIMD3(-0.15, 0, 0.28), SIMD3(0.15, 0, 0.28)])
        }
        return critter
    }

    private func run(_ critter: Critter, frames: Int, target: SIMD3<Float> = .zero, visible: Bool = true,
                     painting: Bool = false, beatPulse: Float = 0) {
        for _ in 0..<frames {
            critter.update(dt: 1.0 / 60, target: target, visible: visible, painting: painting, beatPulse: beatPulse)
        }
    }

    @Test func startsTinyAtItsStartSpot() {
        let critter = Critter(kind: .frog, color: Paint.colors[4], at: SIMD3(1, 2, 3))
        #expect(critter.kind == .frog)
        #expect(critter.bodyNode.simdPosition == SIMD3(1, 2, 3))
        #expect(critter.bodyNode.simdScale.x < 0.01)
        #expect(critter.root.childNodes.contains(critter.bodyNode))
    }

    @Test func growsToItsFullSizeWhenVisible() {
        let critter = makeCritter()
        critter.sizeScale = 1.5
        run(critter, frames: 120)
        #expect(abs(critter.bodyNode.simdScale.x - 1.5) < 0.05)
        #expect(!critter.root.isHidden)
    }

    @Test func hidesAfterShrinkingAway() {
        let critter = makeCritter()
        run(critter, frames: 120)
        run(critter, frames: 180, visible: false)
        #expect(critter.root.isHidden)
    }

    @Test func followsItsTarget() {
        let critter = makeCritter()
        let target = SIMD3<Float>(1.2, -0.5, 0.3)
        run(critter, frames: 300, target: target)
        #expect(simd_distance(critter.position.value, target) < 0.01)
    }

    @Test func leansTowardTheMotion() {
        let critter = makeCritter()
        run(critter, frames: 10, target: SIMD3(3, 0, 0))
        #expect(critter.lean.y > 0)
        #expect(critter.lean.z < 0)
    }

    @Test func moodFollowsWhatItIsDoing() {
        let critter = makeCritter()
        run(critter, frames: 2)
        #expect(critter.mood == .calm)
        run(critter, frames: 2, painting: true)
        #expect(critter.mood == .blowing)
        run(critter, frames: 10, target: SIMD3(30, 0, 0), painting: true)
        #expect(critter.mood == .excited)
    }

    @Test func aReactionWinsThenFades() {
        let critter = makeCritter()
        critter.react(.surprised, for: 0.5)
        run(critter, frames: 10, painting: true)
        #expect(critter.mood == .surprised)
        run(critter, frames: 60, painting: true)
        #expect(critter.mood == .blowing)
    }

    @Test func faceMovesTowardTheMood() {
        let critter = makeCritter()
        critter.react(.surprised, for: 5)
        run(critter, frames: 60)
        #expect(abs(critter.face.eyeScale - Face.target(for: .surprised).eyeScale) < 0.02)
    }

    @Test func gulpMakesItExcited() {
        let critter = makeCritter()
        critter.gulp()
        run(critter, frames: 2)
        #expect(critter.mood == .excited)
    }

    @Test func addFaceBuildsEyesBrowsCheeksAndLips() {
        let critter = makeCritter()
        #expect(critter.eyes.count == 2)
        // Two eyes with brows, two cheeks and the lips.
        #expect(critter.squashNode.childNodes.count == 2 + 2 + 1)
    }

    @Test func eyesOpenWhenAwakeAndCloseWhenAsleep() {
        let awake = makeCritter()
        let asleep = makeCritter()
        asleep.sleepiness = 1
        run(awake, frames: 60)
        run(asleep, frames: 60)
        let open = awake.eyes[0].root.simdScale.y
        let closed = asleep.eyes[0].root.simdScale.y
        #expect(closed < 0.1)
        #expect(open > closed * 5 || open > 0.9)
    }

    @Test func asleepItsClockCrawlsAndItBobsLess() {
        let awake = makeCritter(withFace: false)
        let asleep = makeCritter(withFace: false)
        asleep.sleepiness = 1
        run(awake, frames: 60)
        run(asleep, frames: 60)
        #expect(asleep.clock < awake.clock * 0.1)
    }

    @Test func asleepTheColourIsMuted() {
        let critter = makeCritter(withFace: false)
        critter.sleepiness = 1
        run(critter, frames: 1500)
        let muted = mix(critter.color, SIMD3(0.84, 0.82, 0.78), 0.55)
        #expect(simd_distance(critter.displayedColor, muted) < 0.02)
    }

    @Test func asleepTheBeatDoesNotReachIt() {
        let awake = makeCritter(withFace: false)
        let asleep = makeCritter(withFace: false)
        asleep.sleepiness = 1
        run(awake, frames: 30, beatPulse: 1)
        run(asleep, frames: 30, beatPulse: 1)
        #expect(abs(asleep.squash.value.x - 1) < abs(awake.squash.value.x - 1))
    }

    @Test func defaultBrushIsOnePlainDab() {
        let critter = makeCritter()
        let dabs = critter.dabs(from: SIMD2(0, 0), to: SIMD2(1, 0), radius: 0.1, speed: 2)
        #expect(dabs.count == 1)
        #expect(dabs[0].to == SIMD2(1, 0) && dabs[0].radius == 0.1)
    }

    @Test func aSubclassCanAddItsOwnMotion() {
        final class Wobbler: Critter {
            var frames = 0
            override func animate(dt: Float, painting: Bool, beatPulse: Float, scale: Float, hidden: Bool) { frames += 1 }
            override var facesMotion: Bool { true }
        }
        let wobbler = Wobbler(kind: .snail, color: Paint.colors[3], at: .zero)
        run(wobbler, frames: 30, target: SIMD3(2, 0, 0))
        #expect(wobbler.frames == 30)
        #expect(wobbler.side > 0)
    }

    @Test func facingMotionTurnsBackWhenItStops() {
        final class Turner: Critter { override var facesMotion: Bool { true } }
        let turner = Turner(kind: .snail, color: Paint.colors[3], at: .zero)
        var turned: Float = 0
        for _ in 0..<60 {
            turner.update(dt: 1.0 / 60, target: SIMD3(2, 0, 0), visible: true, painting: false, beatPulse: 0)
            turned = max(turned, turner.side)
        }
        run(turner, frames: 300, target: SIMD3(2, 0, 0))
        #expect(turned > 0.2)
        #expect(abs(turner.side) < 0.05)
    }
}
