//
//  ReportPDFName.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The file names of the PDF reports: plain letters, digits and dashes, so every app and printer can open them.
nonisolated enum ReportPDFName {
    static func painting(at date: Date, calendar: Calendar) -> String {
        "Lookie-Laporan-Lukisan-\(format(date, "yyyy-MM-dd-HHmm", calendar)).pdf"
    }

    // Several paintings of one day in one file.
    static func paintings(count: Int, on day: Date, calendar: Calendar) -> String {
        "Lookie-Laporan-\(count)-Lukisan-\(format(day, "yyyy-MM-dd", calendar)).pdf"
    }

    static func overall(_ range: ReportRange, calendar: Calendar) -> String {
        let start = format(range.start, "yyyy-MM-dd", calendar), end = format(range.end, "yyyy-MM-dd", calendar)
        return start == end ? "Lookie-Laporan-Keseluruhan-\(start).pdf" : "Lookie-Laporan-Keseluruhan-\(start)-sampai-\(end).pdf"
    }

    private static func format(_ date: Date, _ pattern: String, _ calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
