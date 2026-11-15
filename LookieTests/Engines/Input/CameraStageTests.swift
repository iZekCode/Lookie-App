//
//  CameraStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct CameraStageTests {
    @Test func startsInStartingAndAsksTheSourceOnce() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        #expect(stage.status == .starting)
        stage.start()
        stage.start()
        #expect(source.startCalls == 1)
        source.finishStart(.running)
        #expect(stage.status == .running)
    }

    @Test func runningCameraIsNotStartedAgain() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        stage.start()
        source.finishStart(.running)
        stage.start()
        #expect(source.startCalls == 1)
    }

    @Test(arguments: [CameraStatus.denied, .unavailable])
    func blockedAnswerIsKeptAndCanBeRetried(answer: CameraStatus) {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        stage.start()
        source.finishStart(answer)
        #expect(stage.status == answer)
        stage.start()
        #expect(source.startCalls == 2)
        #expect(stage.status == .starting)
        source.finishStart(.running)
        #expect(stage.status == .running)
    }

    @Test func stopHaltsTheSourceAndAllowsAnotherStart() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        stage.start()
        source.finishStart(.running)
        stage.stop()
        #expect(source.stopCalls == 1)
        #expect(stage.status == .starting)
        stage.start()
        #expect(source.startCalls == 2)
    }

    @Test func handFramesReachTheRelay() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        var received = 0
        let listener = NSObject()
        stage.hands.listen(owner: listener) { _ in received += 1 }
        stage.start()
        source.sendHands(HandFrame(hands: [], imageAspect: 1.5))
        #expect(received == 1)
    }

    @Test func bodyTrackingIsOnOnlyWhileSomeoneListens() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        let page = NSObject()
        #expect(!source.bodyPoseEnabled)
        stage.listenToBody(owner: page) { _ in }
        #expect(source.bodyPoseEnabled)
        #expect(source.onBody != nil)
        stage.stopListeningToBody(owner: page)
        #expect(!source.bodyPoseEnabled)
        #expect(source.onBody == nil)
    }

    @Test func aLeavingPageDoesNotSilenceThePageThatTookOver() {
        let source = FakeFrameSource()
        let stage = CameraStage(source: source)
        let first = NSObject()
        let second = NSObject()
        stage.listenToBody(owner: first) { _ in }
        stage.listenToBody(owner: second) { _ in }
        stage.stopListeningToBody(owner: first)
        #expect(source.bodyPoseEnabled)
        #expect(source.onBody != nil)
        stage.stopListeningToBody(owner: second)
        #expect(!source.bodyPoseEnabled)
    }
}
