//
//  CritterMotionTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

struct CritterMotionTests {
    @discardableResult
    private func run(_ motion: inout CritterMotion, frames: Int, target: SIMD3<Float> = .zero, visible: Bool = true,
                     painting: Bool = false, tuning: CritterMotion.Tuning = .init()) -> CritterMotion.Pose? {
        var pose: CritterMotion.Pose?
        for _ in 0..<frames {
            pose = motion.update(dt: 1.0 / 60, target: target, visible: visible, painting: painting, beatPulse: 0, tuning: tuning)
        }
        return pose
    }

    @Test func growsInToItsSizeAndFollowsItsTarget() throws {
        var motion = CritterMotion(at: .zero)
        motion.sizeScale = 1.5
        let pose = try #require(run(&motion, frames: 300, target: SIMD3(1, -0.5, 0.2)))
        #expect(abs(pose.bodyScale - 1.5) < 0.05)
        #expect(simd_distance(motion.position.value, SIMD3(1, -0.5, 0.2)) < 0.01)
        #expect(!pose.hidden)
    }

    @Test func hidesOnceItHasShrunkAway() throws {
        var motion = CritterMotion(at: .zero)
        run(&motion, frames: 120)
        let pose = try #require(run(&motion, frames: 180, visible: false))
        #expect(pose.hidden)
    }

    @Test func leansIntoTheMotion() {
        var motion = CritterMotion(at: .zero)
        run(&motion, frames: 10, target: SIMD3(3, 0, 0))
        #expect(motion.lean.y > 0)
        #expect(motion.lean.z < 0)
    }

    @Test func aReactionWinsOverWhatItIsDoing() {
        var motion = CritterMotion(at: .zero)
        motion.react(.surprised, for: 0.5)
        run(&motion, frames: 10, painting: true)
        #expect(motion.mood == .surprised)
        run(&motion, frames: 60, painting: true)
        #expect(motion.mood == .blowing)
    }

    @Test func asleepItsClockCrawls() {
        var awake = CritterMotion(at: .zero)
        var asleep = CritterMotion(at: .zero)
        asleep.sleepiness = 1
        run(&awake, frames: 60)
        run(&asleep, frames: 60)
        #expect(asleep.clock < awake.clock * 0.1)
    }

    @Test func onlyACharacterThatFacesItsTravelGetsAHeading() throws {
        var plain = CritterMotion(at: .zero)
        var facing = CritterMotion(at: .zero)
        var tuning = CritterMotion.Tuning()
        tuning.facesMotion = true
        #expect(try #require(run(&plain, frames: 30, target: SIMD3(2, 0, 0))).heading == nil)
        #expect(try #require(run(&facing, frames: 30, target: SIMD3(2, 0, 0), tuning: tuning)).heading != nil)
        #expect(facing.side > 0)
    }

    @Test func itsTurnIsTheOneSceneKitGivesForTheSameAngles() {
        let node = SCNNode()
        for e in [SIMD3<Float>(0.3, -0.2, 0.4), SIMD3<Float>(-0.4, 0.1, -0.25)] {
            node.simdEulerAngles = e
            let a = node.simdOrientation.vector, b = CritterMotion.orientation(euler: e).vector
            #expect(min(simd_distance(a, b), simd_distance(a, -b)) < 0.0001)
        }
    }
}
