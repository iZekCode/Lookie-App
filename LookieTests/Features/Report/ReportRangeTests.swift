//
//  ReportRangeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReportRangeTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func nov(_ day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
    }

    private func oct(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: day))!
    }

    @Test func normalisesToStartOfDayAndSwapsReversedDates() {
        let range = ReportRange(start: nov(8, hour: 15), end: nov(2, hour: 9), calendar: calendar)
        #expect(range.start == nov(2))
        #expect(range.end == nov(8))
    }

    @Test func dayPresetIsToday() {
        let range = ReportRange.preset(.day, endingOn: nov(8, hour: 14), earliest: nil, calendar: calendar)
        #expect(range.start == nov(8))
        #expect(range.end == nov(8))
    }

    @Test func weekPresetIsSevenDaysEndingToday() {
        let range = ReportRange.preset(.week, endingOn: nov(8), earliest: nil, calendar: calendar)
        #expect(range.start == nov(2))
        #expect(range.dayCount(calendar: calendar) == 7)
    }

    @Test func monthPresetIsThirtyDaysEndingToday() {
        let range = ReportRange.preset(.month, endingOn: nov(8), earliest: nil, calendar: calendar)
        #expect(range.end == nov(8))
        #expect(range.dayCount(calendar: calendar) == 30)
    }

    @Test func allPresetStartsAtTheEarliestPainting() {
        let range = ReportRange.preset(.all, endingOn: nov(8), earliest: oct(20), calendar: calendar)
        #expect(range.start == oct(20))
        #expect(range.end == nov(8))
    }

    @Test func allPresetWithoutPaintingsIsToday() {
        let range = ReportRange.preset(.all, endingOn: nov(8), earliest: nil, calendar: calendar)
        #expect(range.start == nov(8))
        #expect(range.end == nov(8))
    }

    @Test func dayCountIsInclusive() {
        let range = ReportRange(start: nov(2), end: nov(8), calendar: calendar)
        #expect(range.dayCount(calendar: calendar) == 7)
    }

    @Test func previousRangeHasTheSameLengthAndEndsTheDayBefore() {
        let range = ReportRange(start: nov(2), end: nov(8), calendar: calendar)
        let previous = range.previous(calendar: calendar)
        #expect(previous.start == oct(26))
        #expect(previous.end == nov(1))
    }

    @Test func containsIncludesAllOfBothEndDays() {
        let range = ReportRange(start: nov(2), end: nov(8), calendar: calendar)
        #expect(range.contains(nov(8, hour: 23, minute: 59), calendar: calendar))
        #expect(!range.contains(nov(9), calendar: calendar))
        #expect(!range.contains(nov(1, hour: 23, minute: 59), calendar: calendar))
        #expect(range.contains(nov(2), calendar: calendar))
    }
}
