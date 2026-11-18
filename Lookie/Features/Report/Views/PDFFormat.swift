//
//  PDFFormat.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The dates and times the PDF reports print, in the report's calendar.
enum PDFFormat {
    static func date(_ date: Date, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone).day().month(.wide).year())
    }

    static func time(_ date: Date, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone).hour().minute())
    }

    static func minutes(_ seconds: TimeInterval) -> Int? {
        seconds > 0 ? max(1, Int((seconds / 60).rounded())) : nil
    }
}
