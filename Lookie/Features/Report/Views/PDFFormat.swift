//
//  PDFFormat.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The dates and times the PDF reports print, in the report's calendar.
enum PDFFormat {
    // "12 November 2026".
    static func date(_ date: Date, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone).day().month(.wide).year())
    }

    // "10.15" or "10:15", as the device writes the time.
    static func time(_ date: Date, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone).hour().minute())
    }

    // Under a minute still counts as 1, so a short picture never reads as nothing; nil when there was no time.
    static func minutes(_ seconds: TimeInterval) -> Int? {
        seconds > 0 ? max(1, Int((seconds / 60).rounded())) : nil
    }
}
