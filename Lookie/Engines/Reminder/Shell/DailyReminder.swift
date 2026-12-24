//
//  DailyReminder.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation

// Invites the child to paint every morning; asks for permission once and keeps the next 30 days planned.
final class DailyReminder {
    private let center: any ReminderCenter
    private let paintings: () async -> [Painting]
    private let now: () -> Date
    private let calendar: () -> Calendar
    private var running: Task<Void, Never>?

    init(center: any ReminderCenter = SystemReminderCenter(), paintings: @escaping () async -> [Painting],
         now: @escaping () -> Date = { Date() }, calendar: @escaping () -> Calendar = { .current }) {
        self.center = center
        self.paintings = paintings
        self.now = now
        self.calendar = calendar
    }

    // iPadOS remembers the answer, so the question only shows the very first time.
    func askOnce() async {
        if await center.permission() == .notAsked { await center.askPermission() }
        await refresh()
    }

    // Plans the days again, one run after the other, so an older run never undoes a newer one.
    func refresh() async {
        let previous = running
        let task = Task {
            await previous?.value
            await plan()
        }
        running = task
        await task.value
    }

    private func plan() async {
        let permission = await center.permission()
        let painted = await paintings().map(\.paintedAt)
        let reminders = permission == .allowed
            ? ReminderPlan.reminders(now: now(), calendar: calendar(), paintedAt: painted) : []
        let wanted = Set(reminders.map(\.id))
        let old = await center.scheduledIDs().filter { $0.hasPrefix(ReminderPlan.idPrefix) && !wanted.contains($0) }
        if !old.isEmpty { await center.cancel(ids: old) }
        for reminder in reminders { await center.schedule(reminder) }
    }
}
