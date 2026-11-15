//
//  CameraModeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Testing
@testable import Lookie

struct CameraModeTests {
    @Test func thereAreTwoModesFabricAndOverlay() {
        #expect(CameraMode.allCases == [.off, .overlay])
    }

    @Test func theButtonFlipsBetweenTheTwo() {
        #expect(CameraMode.off.toggled == .overlay)
        #expect(CameraMode.overlay.toggled == .off)
    }

    @Test func offShowsNoCameraPicture() {
        #expect(!CameraMode.off.showsOverlay(cameraRunning: true))
    }

    @Test func overlayShowsThePictureOnlyWhileTheCameraRuns() {
        #expect(CameraMode.overlay.showsOverlay(cameraRunning: true))
        #expect(!CameraMode.overlay.showsOverlay(cameraRunning: false))
    }

    @Test func theCameraPictureIsSeeThrough() {
        #expect(CameraMode.cameraOpacity > 0 && CameraMode.cameraOpacity < 1)
    }
}
