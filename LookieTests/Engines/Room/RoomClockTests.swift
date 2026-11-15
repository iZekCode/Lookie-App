//
//  RoomClockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Testing
@testable import Lookie

@MainActor
struct RoomClockTests {
    @Test func aForcedTimeOfDayIsTheTimeTheRoomsShow() {
        let clock = RoomClock()
        for time in TimeOfDay.allCases {
            clock.forced = time
            #expect(clock.time == time)
        }
    }

    @Test func withoutAForcedTimeTheRealClockDecides() {
        let clock = RoomClock()
        #expect(clock.forced == nil)
        #expect(TimeOfDay.allCases.contains(clock.time))
    }
}
