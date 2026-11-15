//
//  TimeOfDayTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TimeOfDayTests {
    @Test(arguments: [(5, TimeOfDay.morning), (9, .morning), (10, .day), (16, .day),
                      (17, .sunset), (18, .sunset), (19, .night), (23, .night), (0, .night), (4, .night)])
    func hourPicksTheLook(hour: Int, expected: TimeOfDay) {
        #expect(TimeOfDay(hour: hour) == expected)
    }

    @Test func dateUsesTheCalendarHour() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let evening = Date(timeIntervalSince1970: 17 * 3600 + 120)
        #expect(TimeOfDay(date: evening, calendar: calendar) == .sunset)
    }

    @Test func rawValuesAreThePresetNamesOfTheManifest() {
        #expect(TimeOfDay.allCases.map(\.rawValue) == ["Morning", "Day", "Sunset", "Night"])
    }
}
