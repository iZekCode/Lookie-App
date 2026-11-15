//
//  TimeOfDay.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation

// The four looks of the home room, picked from the real clock.
nonisolated enum TimeOfDay: String, CaseIterable, Equatable, Sendable {
    case morning = "Morning", day = "Day", sunset = "Sunset", night = "Night"

    // 5 to 9 is morning, 10 to 16 is day, 17 and 18 is sunset, the rest is night.
    init(hour: Int) {
        switch hour {
        case 5..<10: self = .morning
        case 10..<17: self = .day
        case 17..<19: self = .sunset
        default: self = .night
        }
    }

    init(date: Date, calendar: Calendar = .current) {
        self.init(hour: calendar.component(.hour, from: date))
    }
}
