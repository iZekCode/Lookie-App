//
//  ReminderCenter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation

// The place that keeps the waiting reminders; tests use a pretend one so no real question pops up.
protocol ReminderCenter {
    func permission() async -> ReminderPermission
    func askPermission() async
    func scheduledIDs() async -> [String]
    // A reminder with an id that is already waiting takes its place.
    func schedule(_ reminder: PlannedReminder) async
    func cancel(ids: [String]) async
}
