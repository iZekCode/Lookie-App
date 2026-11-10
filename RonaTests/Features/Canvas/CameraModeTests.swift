//
//  CameraModeTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Testing
@testable import Rona

struct CameraModeTests {
    @Test func theOptionsAreNumberedOneTwoThree() {
        #expect(CameraMode.allCases.map(\.rawValue) == [1, 2, 3])
        #expect(CameraMode.allCases == [.off, .corner, .full])
    }

    @Test func offShowsNoCameraPicture() {
        #expect(!CameraMode.off.showsCorner(cameraRunning: true))
        #expect(!CameraMode.off.showsFull(cameraRunning: true))
    }

    @Test func cornerShowsOnlyTheSmallPictureWhileTheCameraRuns() {
        #expect(CameraMode.corner.showsCorner(cameraRunning: true))
        #expect(!CameraMode.corner.showsCorner(cameraRunning: false))
        #expect(!CameraMode.corner.showsFull(cameraRunning: true))
    }

    @Test func fullShowsOnlyTheBigPictureWhileTheCameraRuns() {
        #expect(CameraMode.full.showsFull(cameraRunning: true))
        #expect(!CameraMode.full.showsFull(cameraRunning: false))
        #expect(!CameraMode.full.showsCorner(cameraRunning: true))
    }

    @Test func theFullPictureIsSeeThrough() {
        #expect(CameraMode.cameraOpacity > 0 && CameraMode.cameraOpacity < 1)
    }
}
