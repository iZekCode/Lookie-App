//
//  PlannedReminder.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation

// One reminder on one day; the time has no time zone, so it follows the clock of wherever the iPad is.
nonisolated struct PlannedReminder: Equatable, Sendable {
    let id: String
    let time: DateComponents
}
