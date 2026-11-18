//
//  MonthGrid.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The boxes of one calendar month: empty ones before the first day so it sits under the right weekday, then every day.
nonisolated struct MonthGrid: Equatable, Sendable {
    let start: Date
    let cells: [Date?]
    let weekdays: [String]

    init(month: Date, calendar: Calendar) {
        let interval = calendar.dateInterval(of: .month, for: month) ?? DateInterval(start: month, duration: 0)
        start = interval.start
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 0
        let lead = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        let first = interval.start
        let days = (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
        cells = Array(repeating: nil, count: lead) + days.map { Optional($0) }
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let offset = calendar.firstWeekday - 1
        weekdays = Array(symbols[offset...] + symbols[..<offset])
    }
}

extension Calendar {
    nonisolated static var indonesian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "id_ID")
        calendar.firstWeekday = 2
        return calendar
    }
}
