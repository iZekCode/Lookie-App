//
//  CameraNoteTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct CameraNoteTests {
    @Test func noNoteWhileTheCameraWorksOrWakes() {
        #expect(CameraNote(status: .running) == nil)
        #expect(CameraNote(status: .starting) == nil)
    }

    @Test func aBlockedCameraGetsAFriendlyNoteThatMentionsTheFinger() {
        for status in [CameraStatus.denied, .unavailable] {
            let note = CameraNote(status: status)
            #expect(note?.text.contains("jari") == true)
        }
        #expect(CameraNote(status: .denied)?.text != CameraNote(status: .unavailable)?.text)
    }
}
