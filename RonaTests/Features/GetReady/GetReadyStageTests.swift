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

    @Test func holdingStillAdvancesOnce() {
        let rig = makeRig()
        rig.stage.begin()
        rig.source.sendBody(body(width: 0.17))
        rig.now = 0.75
        rig.source.sendBody(body(width: 0.17))
        #expect(rig.stage.hint.isInBand)
        #expect(rig.advances == 0)
        rig.now = 1.6
        rig.source.sendBody(body(width: 0.17))
        #expect(rig.advances == 1)
        rig.now = 2
        rig.source.sendBody(body(width: 0.17))
        #expect(rig.advances == 1)
    }

    @Test func movingOutOfTheBandRestartsTheHold() {
        let rig = makeRig()
        rig.stage.begin()
        rig.source.sendBody(body(width: 0.17))
        rig.now = 1.0
        rig.source.sendBody(body(width: 0.30))
        rig.now = 1.1
        rig.source.sendBody(body(width: 0.17))
        rig.now = 2.0
        rig.source.sendBody(body(width: 0.17))
        #expect(rig.advances == 0)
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
