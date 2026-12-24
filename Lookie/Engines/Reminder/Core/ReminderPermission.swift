//
//  ReminderPermission.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation

// What the family answered when the iPad asked if Lookie may send notifications.
nonisolated enum ReminderPermission: Sendable {
    case notAsked
    case denied
    case allowed
}
