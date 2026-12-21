//
//  CelebrationTimerTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 18/11/26.
//

import Testing
@testable import Lookie

struct CelebrationTimerTests {
    @Test func staysQuietUntilTheFinish() {
        var timer = CelebrationTimer()
        let r1 = timer.update(dt: 10, finished: false, voiceSpeaking: false)
        #expect(!r1)
    }

    @Test func waitsAMomentAfterTheFinish() {
        var timer = CelebrationTimer()
        let r2 = timer.update(dt: 0.05, finished: true, voiceSpeaking: false)
        #expect(!r2)
        let r3 = timer.update(dt: 0.1, finished: true, voiceSpeaking: false)
        #expect(r3)
    }

    @Test func waitsForTheVoiceToStopTalking() {
        var timer = CelebrationTimer()
        let r4 = timer.update(dt: 2, finished: true, voiceSpeaking: true)
        #expect(!r4)
        let r5 = timer.update(dt: 0.1, finished: true, voiceSpeaking: false)
        #expect(r5)
    }

    @Test func doesNotWaitForeverOnTheVoice() {
        var timer = CelebrationTimer()
        let r6 = timer.update(dt: 5, finished: true, voiceSpeaking: true)
        #expect(!r6)
        let r7 = timer.update(dt: 2, finished: true, voiceSpeaking: true)
        #expect(r7)
    }

    @Test func appearsOnlyOncePerFinish() {
        var timer = CelebrationTimer()
        let r8 = timer.update(dt: 2, finished: true, voiceSpeaking: false)
        #expect(r8)
        let r9 = timer.update(dt: 2, finished: true, voiceSpeaking: false)
        #expect(!r9)
    }

    @Test func canAppearAgainAfterAnUndo() {
        var timer = CelebrationTimer()
        _ = timer.update(dt: 2, finished: true, voiceSpeaking: false)
        _ = timer.update(dt: 0.1, finished: false, voiceSpeaking: false)
        let r10 = timer.update(dt: 2, finished: true, voiceSpeaking: false)
        #expect(r10)
    }

    @Test func aPictureCelebratedBeforeTheAppClosedIsNotCelebratedAgain() {
        var timer = CelebrationTimer(shown: true)
        let due1 = timer.update(dt: 10, finished: true, voiceSpeaking: false)
        #expect(!due1)
    }
}
