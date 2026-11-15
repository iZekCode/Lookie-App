//
//  CameraStatusTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct CameraStatusTests {
    @Test func onlyRunningIsRunning() {
        #expect(CameraStatus.running.isRunning)
        #expect(!CameraStatus.starting.isRunning)
        #expect(!CameraStatus.denied.isRunning)
        #expect(!CameraStatus.unavailable.isRunning)
    }

    @Test func deniedAndUnavailableAreBlocked() {
        #expect(CameraStatus.denied.isBlocked)
        #expect(CameraStatus.unavailable.isBlocked)
        #expect(!CameraStatus.starting.isBlocked)
        #expect(!CameraStatus.running.isBlocked)
    }
}
