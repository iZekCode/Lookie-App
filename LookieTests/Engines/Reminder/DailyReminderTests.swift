//
//  DailyReminderTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct DailyReminderTests {
    private let center = FakeCenter()
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func reminder(now: Date, painted: [Painting] = []) -> DailyReminder {
        DailyReminder(center: center, paintings: { painted }, now: { now }, calendar: { [calendar] in calendar })
    }

    @Test func theFirstLaunchAsksAndThenSchedules() async {
        center.answer = .allowed
        await reminder(now: date(3, 8)).askOnce()
        #expect(center.asked == 1)
        #expect(center.scheduled.count == 30)
    }

    @Test func aNoIsRespectedAndNeverAskedAgain() async {
        center.answer = .denied
        let reminder = reminder(now: date(3, 8))
        await reminder.askOnce()
        await reminder.askOnce()
        await reminder.refresh()
        #expect(center.asked == 1)
        #expect(center.scheduled.isEmpty)
    }

    @Test func refreshNeverAsks() async {
        await reminder(now: date(3, 8)).refresh()
        #expect(center.asked == 0)
        #expect(center.scheduled.isEmpty)
    }

    @Test func aYesGivenLaterInSettingsStartsTheReminder() async {
        center.status = .denied
        let reminder = reminder(now: date(3, 8))
        await reminder.askOnce()
        #expect(center.scheduled.isEmpty)
        center.status = .allowed
        await reminder.refresh()
        #expect(center.asked == 0)
        #expect(center.scheduled.count == 30)
    }

    @Test func switchingOffInSettingsClearsTheReminders() async {
        center.status = .allowed
        let reminder = reminder(now: date(3, 8))
        await reminder.refresh()
        center.status = .denied
        await reminder.refresh()
        #expect(center.scheduled.isEmpty)
    }

    @Test func schedulingAgainMakesNoDoubles() async {
        center.status = .allowed
        let reminder = reminder(now: date(3, 8))
        async let first: Void = reminder.refresh()
        async let second: Void = reminder.refresh()
        _ = await (first, second)
        await reminder.refresh()
        #expect(center.scheduled.count == 30)
    }

    @Test func savingAPaintingTakesTodayAwayAndKeepsTomorrow() async {
        center.status = .allowed
        await reminder(now: date(3, 8)).refresh()
        #expect(center.scheduled.contains("daily-reminder-2026-12-03"))
        await reminder(now: date(3, 9), painted: [Painting(paintedAt: date(3, 9))]).refresh()
        #expect(!center.scheduled.contains("daily-reminder-2026-12-03"))
        #expect(center.scheduled.contains("daily-reminder-2026-12-04"))
        #expect(center.scheduled.count == 30)
    }

    @Test func aDeletedPaintingStillCounts() async {
        center.status = .allowed
        await reminder(now: date(3, 9), painted: [Painting(paintedAt: date(3, 8), deletedAt: date(3, 9))]).refresh()
        #expect(!center.scheduled.contains("daily-reminder-2026-12-03"))
    }

    @Test func otherNotificationsAreLeftAlone() async {
        center.status = .allowed
        center.scheduled = ["something-else", "daily-reminder-2026-11-01"]
        await reminder(now: date(3, 8)).refresh()
        #expect(center.scheduled.contains("something-else"))
        #expect(!center.scheduled.contains("daily-reminder-2026-11-01"))
    }
}

// Stands in for the notifications of the iPad, so no real question pops up.
@MainActor
private final class FakeCenter: ReminderCenter {
    var status = ReminderPermission.notAsked
    var answer = ReminderPermission.allowed
    var asked = 0
    var scheduled: Set<String> = []

    func permission() async -> ReminderPermission { status }

    func askPermission() async {
        asked += 1
        status = answer
    }

    func scheduledIDs() async -> [String] {
        await Task.yield()
        return Array(scheduled)
    }

    func schedule(_ reminder: PlannedReminder) async {
        await Task.yield()
        scheduled.insert(reminder.id)
    }

    func cancel(ids: [String]) async { scheduled.subtract(ids) }
}
