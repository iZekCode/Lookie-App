//
//  TimelapseStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Rona

@MainActor
struct TimelapseStageTests {
    private func play(_ stage: TimelapseStage, seconds: Double) {
        var time = 0.0
        while time < seconds {
            stage.tick(dt: 1.0 / 60)
            time += 1.0 / 60
        }
    }

    @Test func playsThroughShowsTheSavedPictureAndFinishesOnce() {
        let stage = TimelapseStage(recording: .sample(seconds: 1), finalImage: nil, audio: nil)
        var finished = 0
        stage.onFinish = { finished += 1 }
        stage.start()
        defer { stage.stop() }

        play(stage, seconds: 0.5)
        #expect(!stage.showsFinal)
        play(stage, seconds: 1.5)
        #expect(stage.showsFinal)
        #expect(finished == 0)

        play(stage, seconds: TimelapseStage.holdSeconds + 0.5)
        #expect(finished == 1)
        play(stage, seconds: 1)
        #expect(finished == 1)
    }

    @Test func skipJumpsToTheEndAtOnce() {
        let stage = TimelapseStage(recording: .sample(seconds: 10), finalImage: nil, audio: nil)
        stage.start()
        defer { stage.stop() }
        play(stage, seconds: 0.5)

        stage.skip()

        #expect(stage.showsFinal)
    }

    @Test func progressGrowsFromNothingToTheWholeReplay() {
        let stage = TimelapseStage(recording: .sample(seconds: 10), finalImage: nil, audio: nil)
        stage.start()
        defer { stage.stop() }
        #expect(stage.progress == 0)

        stage.skip()

        #expect(stage.progress == 1)
    }

    @Test func finishingClosesTheReplayWhileItPlays() {
        let stage = TimelapseStage(recording: .sample(seconds: 10), finalImage: nil, audio: nil)
        var finished = 0
        stage.onFinish = { finished += 1 }
        stage.start()

        stage.finish()
        stage.finish()
        play(stage, seconds: 20)

        #expect(finished == 1)
        #expect(!stage.showsFinal)
    }

    @Test func aRecordingOfOneMomentGoesStraightToThePicture() {
        let stage = TimelapseStage(recording: .sample(dabs: 1), finalImage: nil, audio: nil)
        stage.start()
        defer { stage.stop() }

        play(stage, seconds: 0.1)

        #expect(stage.showsFinal)
    }

    @Test func theCameraWindowShowsOnlyWhenTheFeatureIsOnAndThereAreFrames() {
        let frames = CameraTimelapse(frames: [Data([1])])
        func camera(_ timelapse: CameraTimelapse?, enabled: Bool) -> CameraTimelapse? {
            TimelapseStage(recording: .sample(), finalImage: nil, audio: nil, camera: timelapse, cameraEnabled: enabled).camera
        }
        #expect(camera(frames, enabled: false) == nil)
        #expect(camera(frames, enabled: true) == frames)
        #expect(camera(CameraTimelapse(), enabled: true) == nil)
        #expect(camera(nil, enabled: true) == nil)
        #expect(TimelapseStage(recording: .sample(), finalImage: nil, audio: nil, camera: frames).camera == frames)
    }
}
