//
//  ReminderPlan.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation

// Picks the next 30 days that get a reminder; today is left out once it is ten o'clock or a painting was made today.
nonisolated enum ReminderPlan {
    static let hour = 10
    static let minute = 0
    static let count = 30
    static let idPrefix = "daily-reminder-"

    static func reminders(now: Date, calendar: Calendar, paintedAt: [Date]) -> [PlannedReminder] {
        let today = calendar.startOfDay(for: now)
        let clock = calendar.dateComponents([.hour, .minute], from: now)
        let isPast = (clock.hour ?? 0, clock.minute ?? 0) >= (hour, minute)
        let hasPainted = paintedAt.contains { calendar.isDate($0, inSameDayAs: now) }
        let first = isPast || hasPainted ? 1 : 0
        return (first..<first + count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map { reminder(on: $0, calendar: calendar) }
        }
    }

    // The time is written in the iPad's own calendar, because that is how iPadOS reads it; the id always uses the common calendar.
    private static func reminder(on day: Date, calendar: Calendar) -> PlannedReminder {
        var time = calendar.dateComponents([.era, .year, .month, .day], from: day)
        time.hour = hour
        time.minute = minute
        var common = Calendar(identifier: .gregorian)
        common.timeZone = calendar.timeZone
        let date = common.dateComponents([.year, .month, .day], from: day)
        let id = idPrefix + String(format: "%04d-%02d-%02d", date.year ?? 0, date.month ?? 0, date.day ?? 0)
        return PlannedReminder(id: id, time: time)
    }
}
