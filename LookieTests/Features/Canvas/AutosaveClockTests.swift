//
//  AutosaveClockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Testing
@testable import Lookie

struct AutosaveClockTests {
    @Test func savesEveryFiveSecondsWhileThePaintChanges() {
        var clock = AutosaveClock()
        let due1 = clock.advance(by: 4.9, revision: 1, busy: false)
        #expect(!due1)
        let due2 = clock.advance(by: 0.2, revision: 2, busy: false)
        #expect(due2)
        clock.started(revision: 2)
        let due3 = clock.advance(by: 4.9, revision: 3, busy: false)
        #expect(!due3)
        let due4 = clock.advance(by: 0.2, revision: 3, busy: false)
        #expect(due4)
    }

    @Test func unchangedPaintIsNotSavedAgain() {
        var clock = AutosaveClock()
        clock.started(revision: 7)
        let due5 = clock.advance(by: 60, revision: 7, busy: false)
        #expect(!due5)
        let due6 = clock.advance(by: 0.1, revision: 8, busy: false)
        #expect(due6)
    }

    @Test func waitsForASaveThatIsStillBeingWritten() {
        var clock = AutosaveClock()
        let due7 = clock.advance(by: 20, revision: 1, busy: true)
        #expect(!due7)
        let due8 = clock.advance(by: 0.1, revision: 1, busy: false)
        #expect(due8)
    }

    @Test func aFailedSaveIsTriedAgainAfterTheUsualWait() {
        var clock = AutosaveClock()
        clock.started(revision: 3)
        clock.failed()
        let due9 = clock.advance(by: 4.9, revision: 3, busy: false)
        #expect(!due9)
        let due10 = clock.advance(by: 0.2, revision: 3, busy: false)
        #expect(due10)
    }
}
