//
//  GetReadyStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Testing
@testable import Rona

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

    @Test func waitsOnSetupUntilTheGrownUpStarts() {
        let rig = makeRig()
        rig.stage.begin()
        rig.now = 5
        rig.source.sendBody(fullBody())
        #expect(rig.stage.step == .setup)
        rig.stage.startLooking()
        #expect(rig.stage.step == .opening)
    }

    @Test func catchingBothBrushesCountsDownAndAdvancesOnce() {
        let rig = makeRig()
        var cues: [CalibrationCue] = []
        rig.stage = GetReadyStage(camera: rig.camera, clock: { [unowned rig] in rig.now },
                                  onCue: { cues.append($0) }, onAdvance: { [unowned rig] in rig.advances += 1 })
        rig.stage.begin()
        rig.stage.startLooking()
        rig.source.sendHands(HandFrame(hands: raised.map { open(at: $0) }, imageAspect: 1.5))
        for t in [1.3, 1.4, 2.3] {
            rig.now = t
            rig.source.sendBody(fullBody())
        }
        #expect(rig.stage.seenParts == Set(UpperBodyPart.allCases))
        #expect(rig.stage.step == .catching)
        let homes = rig.stage.brushes.map(\.home)
        rig.now = 2.4
        rig.source.sendBody(fullBody(wrists: homes))
        #expect(rig.stage.step == .squeezing)
        rig.now = 20
        rig.source.sendBody(fullBody(wrists: homes))
        #expect(rig.stage.step == .squeezing)
        rig.source.sendHands(HandFrame(hands: homes.map(fist), imageAspect: 1.5))
        for t in [20.1, 20.2, 21.3, 22.3] {
            rig.now = t
            rig.source.sendBody(fullBody(wrists: homes))
        }
        #expect(rig.advances == 0)
        rig.now = 23.3
        rig.source.sendBody(fullBody(wrists: homes))
        #expect(rig.advances == 1)
        rig.now = 24
        rig.source.sendBody(fullBody(wrists: homes))
        #expect(rig.advances == 1)
        #expect(cues.first == .found)
        #expect(cues.contains(.caught))
    }

    @Test func aFistOnTheHandCameraSqueezesTheBrush() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.startLooking()
        rig.source.sendHands(HandFrame(hands: raised.map { open(at: $0) }, imageAspect: 1.5))
        for t in [1.3, 1.4, 2.3] {
            rig.now = t
            rig.source.sendBody(fullBody())
        }
        let homes = rig.stage.brushes.map(\.home)
        rig.now = 2.4
        rig.source.sendBody(fullBody(wrists: homes))
        rig.source.sendHands(HandFrame(hands: homes.map(fist), imageAspect: 1.5))
        for t in [2.5, 2.6] {
            rig.now = t
            rig.source.sendBody(fullBody(wrists: homes))
        }
        #expect(rig.stage.step == .countdown(3))
    }

    @Test func withoutPalmsTheHandsStayRedAndTheStepWaits() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.startLooking()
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

    @Test func lewatiOnTheStandGuideOnlyMovesOnToTheCamera() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.leaveStep()
        #expect(rig.stage.step != .setup)
        #expect(rig.advances == 0)
    }

    @Test func lewatiAfterTheStandGuideLeavesCalibration() {
        let rig = makeRig()
        rig.stage.begin()
        rig.stage.leaveStep()
        rig.stage.leaveStep()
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
