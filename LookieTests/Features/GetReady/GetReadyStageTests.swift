//
//  GetReadyStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

@MainActor
struct GetReadyStageTests {
    @MainActor private final class Rig {
        let source = FakeFrameSource()
        let camera: CameraStage
        var now = 0.0
        var advances = 0
        var stage: GetReadyStage!

        init() {
            camera = CameraStage(source: source)
            stage = GetReadyStage(camera: camera, clock: { [unowned self] in now }, onAdvance: { [unowned self] in advances += 1 })
        }
    }

    private func makeRig() -> Rig { Rig() }

    private func body(width: Float, centerX: Float = 0.5, aspect: Float = 1.5) -> BodyFrame {
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        points[BodyJoint.leftShoulder.rawValue] = BodyPoint(location: SIMD2(centerX - width / 2, 0.6), confidence: 0.9)
        points[BodyJoint.rightShoulder.rawValue] = BodyPoint(location: SIMD2(centerX + width / 2, 0.6), confidence: 0.9)
        return BodyFrame(points: points, imageAspect: aspect)
    }

    @Test func beginWakesTheCameraAndListensForBodies() {
        let rig = makeRig()
        rig.stage.begin()
        #expect(rig.source.startCalls == 1)
        #expect(rig.source.bodyPoseEnabled)
        #expect(rig.stage.mode == .waking)
        rig.source.finishStart(.running)
        #expect(rig.stage.mode == .checking)
    }

    @Test func endStopsListeningButLeavesTheCameraRunning() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.end()
        #expect(!rig.source.bodyPoseEnabled)
        #expect(rig.source.stopCalls == 0)
    }

    @Test func framesDriveTheDistanceAndTheAspect() {
        let rig = makeRig()
        rig.stage.begin()
        rig.source.sendBody(body(width: 0.05, aspect: 1.78))
        #expect(rig.stage.distance == .tooFar)
        #expect(rig.stage.hint.text == "Maju sedikit")
        #expect(abs(rig.stage.aspect - 1.78) < 0.001)
        rig.source.sendBody(body(width: 0.4))
        #expect(rig.stage.distance == .tooClose)
        rig.source.sendBody(body(width: 0.17, centerX: 0.95))
        #expect(rig.stage.distance == .offCenter)
    }

    private let raised: [SIMD2<Float>] = [SIMD2(0.28, 0.37), SIMD2(0.72, 0.37)]

    private func fullBody(wrists: [SIMD2<Float>]? = nil) -> BodyFrame {
        var frame = body(width: 0.17)
        frame.points[BodyJoint.nose.rawValue] = BodyPoint(location: SIMD2(0.5, 0.35), confidence: 0.9)
        frame.points[BodyJoint.leftElbow.rawValue] = BodyPoint(location: SIMD2(0.3, 0.55), confidence: 0.9)
        frame.points[BodyJoint.rightElbow.rawValue] = BodyPoint(location: SIMD2(0.7, 0.55), confidence: 0.9)
        for (joint, p) in zip([BodyJoint.leftWrist, .rightWrist], wrists ?? raised) {
            frame.points[joint.rawValue] = BodyPoint(location: p, confidence: 0.9)
        }
        return frame
    }

    @Test func speaksTheNoteOnceItHasStayedForAMoment() {
        let rig = makeRig()
        var said: [String] = []
        rig.stage = GetReadyStage(camera: rig.camera, clock: { [unowned rig] in rig.now },
                                  speak: { said.append($0) }, onAdvance: { [unowned rig] in rig.advances += 1 })
        rig.stage.begin()
        for t in [1.3, 1.5, 1.8, 2.5] {
            rig.now = t
            rig.source.sendBody(body(width: 0.05))
        }
        #expect(rig.stage.line?.text == "Maju sedikit")
        #expect(said == ["maju-sedikit"])
    }

    @Test func staysQuietWhileTheVoiceIsStillTalking() {
        let rig = makeRig()
        var said: [String] = []
        rig.stage = GetReadyStage(camera: rig.camera, clock: { [unowned rig] in rig.now },
                                  speak: { said.append($0) }, isSpeaking: { true }, onAdvance: { [unowned rig] in rig.advances += 1 })
        rig.stage.begin()
        for t in [1.3, 1.8, 2.5, 4] {
            rig.now = t
            rig.source.sendBody(body(width: 0.05))
        }
        #expect(said.isEmpty)
    }

    @Test func beginStartsWithTheEyeOpening() {
        let rig = makeRig()
        rig.stage.begin()
        #expect(rig.stage.step == .opening)
        rig.now = 1.2
        rig.source.sendBody(fullBody())
        #expect(rig.stage.step == .finding)
    }

    private func spread(at palm: SIMD2<Float>) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = palm + SIMD2(0, 0.06)
        joints[HandJoint.indexMCP.rawValue] = palm - SIMD2(0, 0.03)
        joints[HandJoint.littleMCP.rawValue] = palm - SIMD2(0, 0.03)
        joints[HandJoint.indexPIP.rawValue] = palm - SIMD2(0, 0.08)
        joints[HandJoint.indexTip.rawValue] = palm - SIMD2(0, 0.15)
        return HandObservation(joints: joints, confidence: 0.9)
    }

    // Walks the stage to the moment both animals are caught and the buckets are out; gives back where the animals are.
    private func reachFilling(_ rig: Rig) -> [SIMD2<Float>] {
        rig.stage.begin()
        rig.source.sendHands(HandFrame(hands: raised.map { open(at: $0) }, imageAspect: 1.5))
        for t in [1.3, 1.4, 2.3] {
            rig.now = t
            rig.source.sendBody(fullBody())
        }
        let spots = rig.stage.critters.map(\.position)
        rig.now = 2.4
        rig.source.sendHands(HandFrame(hands: spots.map { spread(at: $0) }, imageAspect: 1.5))
        rig.source.sendBody(fullBody(wrists: spots))
        return spots
    }

    @Test func catchingFillingAndReleasingCountsDownAndAdvancesOnce() {
        let rig = makeRig()
        var cues: [CalibrationCue] = []
        rig.stage = GetReadyStage(camera: rig.camera, clock: { [unowned rig] in rig.now },
                                  onCue: { cues.append($0) }, onAdvance: { [unowned rig] in rig.advances += 1 })
        let spots = reachFilling(rig)
        #expect(rig.stage.seenParts == Set(UpperBodyPart.allCases))
        #expect(rig.stage.critters.count == 2)
        #expect(rig.stage.step == .filling)
        rig.source.sendHands(HandFrame(hands: spots.map { fist(at: $0) }, imageAspect: 1.5))
        var t = 2.4
        while rig.stage.step == .filling && t < 20 {
            t += 0.1
            rig.now = t
            rig.source.sendBody(fullBody(wrists: spots))
        }
        #expect(rig.stage.step == .releasing)
        #expect(rig.stage.fills.allSatisfy { $0.isFull })
        rig.source.sendHands(HandFrame(hands: spots.map { spread(at: $0) }, imageAspect: 1.5))
        for _ in 0..<2 {
            t += 0.5
            rig.now = t
            rig.source.sendBody(fullBody(wrists: spots))
        }
        #expect(rig.stage.step == .countdown(3))
        #expect(rig.advances == 0)
        rig.now = t + 3.2
        rig.source.sendBody(fullBody(wrists: spots))
        #expect(rig.advances == 1)
        rig.now = t + 4.5
        rig.source.sendBody(fullBody(wrists: spots))
        #expect(rig.advances == 1)
        #expect(cues.first == .found)
        for cue in [CalibrationCue.caught, .poured, .filled, .released] { #expect(cues.contains(cue)) }
    }

    @Test func aFistOnTheHandCameraPoursPaintIntoTheBucket() {
        let rig = makeRig()
        let spots = reachFilling(rig)
        rig.source.sendHands(HandFrame(hands: spots.map { fist(at: $0) }, imageAspect: 1.5))
        for t in [2.5, 2.6, 2.7] {
            rig.now = t
            rig.source.sendBody(fullBody(wrists: spots))
        }
        #expect(rig.stage.fills.contains { $0.level > 0 })
    }

    @Test func beginAgainGivesAFreshGame() {
        let rig = makeRig()
        let spots = reachFilling(rig)
        rig.source.sendHands(HandFrame(hands: spots.map { fist(at: $0) }, imageAspect: 1.5))
        for t in [2.5, 2.6, 2.7] {
            rig.now = t
            rig.source.sendBody(fullBody(wrists: spots))
        }
        #expect(rig.stage.fills.contains { $0.level > 0 })
        rig.stage.end()
        rig.stage.begin()
        #expect(rig.stage.step == .opening)
        #expect(rig.stage.critters.isEmpty)
        #expect(rig.stage.fills.allSatisfy { $0.level == 0 })
    }

    @Test func withoutPalmsTheHandsStayRedAndTheStepWaits() {
        let rig = makeRig()
        rig.stage.begin()
        for t in [1.3, 1.4, 2.3, 3.0] {
            rig.now = t
            rig.source.sendBody(fullBody())
        }
        #expect(!rig.stage.seenParts.contains(.leftHand))
        #expect(rig.stage.seenParts.contains(.leftForearm))
        #expect(rig.stage.step == .finding)
    }

    private func open(at palm: SIMD2<Float>) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = palm + SIMD2(0, 0.04)
        joints[HandJoint.indexMCP.rawValue] = palm
        joints[HandJoint.littleMCP.rawValue] = palm
        return HandObservation(joints: joints, confidence: 0.9)
    }

    private func fist(at palm: SIMD2<Float>) -> HandObservation {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = palm
        joints[HandJoint.indexMCP.rawValue] = palm
        joints[HandJoint.littleMCP.rawValue] = palm
        return HandObservation(joints: joints, confidence: 0.9)
    }

    @Test func skipAdvancesOnlyOnce() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.skip()
        rig.stage.skip()
        #expect(rig.advances == 1)
    }

    @Test func framesAfterSkipAreIgnored() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.skip()
        rig.source.sendBody(body(width: 0.05))
        #expect(rig.stage.distance == .noPerson)
    }

    @Test func beginAgainResetsTheCheck() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.skip()
        rig.stage.end()
        rig.stage.begin()
        #expect(!rig.stage.hasAdvanced)
        rig.stage.skip()
        #expect(rig.advances == 2)
    }

    @Test func deniedCameraShowsTheNoticeAndSkipStillWorks() {
        let rig = makeRig()
        rig.stage.begin()
        rig.source.finishStart(.denied)
        #expect(rig.stage.mode == .denied)
        rig.stage.skip()
        #expect(rig.advances == 1)
    }

    @Test func unavailableCameraShowsItsNotice() {
        let rig = makeRig()
        rig.stage.begin()
        rig.source.finishStart(.unavailable)
        #expect(rig.stage.mode == .unavailable)
    }

    @Test func retryAsksAgainOnlyWhenBlocked() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.retryCameraIfBlocked()
        #expect(rig.source.startCalls == 1)
        rig.source.finishStart(.denied)
        rig.stage.retryCameraIfBlocked()
        #expect(rig.source.startCalls == 2)
        rig.source.finishStart(.running)
        rig.stage.retryCameraIfBlocked()
        #expect(rig.source.startCalls == 2)
    }

    @Test func noShouldersMeansNoPerson() {
        let rig = makeRig()
        rig.stage.begin()
        let empty = BodyFrame(points: [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count), imageAspect: 1.5)
        rig.source.sendBody(empty)
        #expect(rig.stage.distance == .noPerson)
    }
}
