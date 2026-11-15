//
//  QuestDayTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct QuestDayTests {
    private var jakarta: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }

    @Test func ordinalCountsDaysSinceTheEpoch() {
        #expect(QuestDay(year: 1970, month: 1, day: 1).ordinal == 0)
        #expect(QuestDay(year: 1969, month: 12, day: 31).ordinal == -1)
        #expect(QuestDay(year: 2000, month: 3, day: 1).ordinal == 11017)
        #expect(QuestDay(year: 2024, month: 2, day: 29).ordinal == 19782)
        #expect(QuestDay(year: 2026, month: 11, day: 8).ordinal == 20765)
    }

    @Test func ordinalRoundTripsOverManyYears() {
        for ordinal in stride(from: -800, through: 40_000, by: 1) {
            let day = QuestDay(ordinal: ordinal)
            #expect(QuestDay(year: day.year, month: day.month, day: day.day).ordinal == ordinal)
        }
    }

    @Test func consecutiveDaysDifferByOne() {
        let endOfYear = QuestDay(year: 2026, month: 12, day: 31)
        #expect(QuestDay(ordinal: endOfYear.ordinal + 1) == QuestDay(year: 2027, month: 1, day: 1))
        let leap = QuestDay(year: 2028, month: 2, day: 28)
        #expect(QuestDay(ordinal: leap.ordinal + 1) == QuestDay(year: 2028, month: 2, day: 29))
        #expect(QuestDay(ordinal: leap.ordinal + 2) == QuestDay(year: 2028, month: 3, day: 1))
    }

    @Test func dayFollowsTheLocalCalendar() {
        // 23:30 and 00:30 local are one hour apart but two days, and the same day in UTC.
        let late = jakarta.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 23, minute: 30))!
        let early = jakarta.date(from: DateComponents(year: 2026, month: 11, day: 2, hour: 0, minute: 30))!
        #expect(QuestDay(late, calendar: jakarta) == QuestDay(year: 2026, month: 11, day: 1))
        #expect(QuestDay(early, calendar: jakarta) == QuestDay(year: 2026, month: 11, day: 2))
    }
}
