//
//  ReminderPlanTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReminderPlanTests {
    private let calendar = Self.calendar(.gregorian)

    private static func calendar(_ identifier: Calendar.Identifier, zone: String = "Asia/Jakarta") -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    private func ids(now: Date, paintedAt: [Date] = []) -> [String] {
        ReminderPlan.reminders(now: now, calendar: calendar, paintedAt: paintedAt).map(\.id)
    }

    @Test func startsTodayWhenNothingIsPaintedYet() {
        let ids = ids(now: date(2026, 12, 3, 8))
        #expect(ids.count == 30)
        #expect(ids.first == "daily-reminder-2026-12-03")
    }

    @Test func skipsOnlyTodayWhenAPaintingWasSavedToday() {
        let ids = ids(now: date(2026, 12, 3, 9), paintedAt: [date(2026, 12, 3, 8), date(2026, 12, 3, 0)])
        #expect(ids.count == 30)
        #expect(ids.first == "daily-reminder-2026-12-04")
    }

    @Test func aPaintingFromYesterdayDoesNotSkipToday() {
        #expect(ids(now: date(2026, 12, 3, 8), paintedAt: [date(2026, 12, 2, 23, 59)]).first == "daily-reminder-2026-12-03")
    }

    @Test(arguments: [(9, 59, 59, "03"), (10, 0, 0, "04"), (15, 0, 0, "04")])
    func startsTomorrowFromTenOClock(hour: Int, minute: Int, second: Int, day: String) {
        #expect(ids(now: date(2026, 12, 3, hour, minute, second)).first == "daily-reminder-2026-12-\(day)")
    }

    @Test func goesOnIntoTheNextMonthAndYear() {
        let ids = ids(now: date(2026, 12, 24, 8))
        #expect(ids[7] == "daily-reminder-2026-12-31")
        #expect(ids[8] == "daily-reminder-2027-01-01")
        #expect(ids.last == "daily-reminder-2027-01-22")
    }

    @Test func knowsTheLeapDay() {
        let ids = ids(now: date(2028, 2, 28, 8))
        #expect(Array(ids.prefix(3)) == ["daily-reminder-2028-02-28", "daily-reminder-2028-02-29", "daily-reminder-2028-03-01"])
    }

    @Test func noDayComesTwice() {
        #expect(Set(ids(now: date(2026, 12, 24, 8))).count == 30)
    }

    @Test func everyReminderIsAtTenAndFollowsTheLocalClock() {
        for reminder in ReminderPlan.reminders(now: date(2026, 12, 24, 8), calendar: calendar, paintedAt: []) {
            #expect(reminder.time.hour == 10)
            #expect(reminder.time.minute == 0)
            #expect(reminder.time.timeZone == nil)
            #expect(reminder.time.calendar == nil)
        }
    }

    @Test func todayIsTheDayOfTheGivenTimeZone() {
        let honolulu = Self.calendar(.gregorian, zone: "Pacific/Honolulu")
        let plan = ReminderPlan.reminders(now: date(2026, 12, 3, 2), calendar: honolulu, paintedAt: [])
        #expect(plan.first?.id == "daily-reminder-2026-12-02")
    }

    @Test func anotherCalendarKeepsTheIDsAndWritesItsOwnYear() throws {
        let buddhist = Self.calendar(.buddhist)
        let first = try #require(ReminderPlan.reminders(now: date(2026, 12, 3, 8), calendar: buddhist, paintedAt: []).first)
        #expect(first.id == "daily-reminder-2026-12-03")
        #expect(first.time.year == 2569)
        #expect(first.time.hour == 10)
    }
}
