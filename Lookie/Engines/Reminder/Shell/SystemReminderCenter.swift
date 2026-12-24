//
//  SystemReminderCenter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation
import UserNotifications

// Keeps the reminders in the notifications of iPadOS; the text is translated when it shows, so it follows the iPad's language.
struct SystemReminderCenter: ReminderCenter {
    static let textKey = "Ada tantangan baru hari ini. Siap melukis?"

    private var center: UNUserNotificationCenter { .current() }

    func permission() async -> ReminderPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .denied
        default: .allowed
        }
    }

    func askPermission() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    func scheduledIDs() async -> [String] {
        await center.pendingNotificationRequests().map(\.identifier)
    }

    func schedule(_ reminder: PlannedReminder) async {
        let content = UNMutableNotificationContent()
        content.body = NSString.localizedUserNotificationString(forKey: Self.textKey, arguments: nil)
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: reminder.time, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
    }

    func cancel(ids: [String]) async {
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
