//
//  ReportRange.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation

// A run of whole days the report looks at, from the first day to the last day, both included.
nonisolated struct ReportRange: Equatable, Sendable {
    // The quick choices: today, the last 7 days, the last 30 days, or everything painted so far.
    enum Preset: CaseIterable, Sendable {
        case day, week, month, all
    }

    let start: Date
    let end: Date

    // Both dates become the start of their day, and a start after the end swaps with it.
    init(start: Date, end: Date, calendar: Calendar) {
        let first = calendar.startOfDay(for: start)
        let last = calendar.startOfDay(for: end)
        self.start = min(first, last)
        self.end = max(first, last)
    }

    static func preset(_ preset: Preset, endingOn today: Date, earliest: Date?, calendar: Calendar) -> ReportRange {
        let last = calendar.startOfDay(for: today)
        let days: Int
        switch preset {
        case .day: days = 1
        case .week: days = 7
        case .month: days = 30
        case .all:
            let first = earliest.map { min(calendar.startOfDay(for: $0), last) } ?? last
            return ReportRange(start: first, end: last, calendar: calendar)
        }
        let first = calendar.date(byAdding: .day, value: 1 - days, to: last) ?? last
        return ReportRange(start: first, end: last, calendar: calendar)
    }

    func dayCount(calendar: Calendar) -> Int {
        (calendar.dateComponents([.day], from: start, to: end).day ?? 0) + 1
    }

    // True for any moment from the first minute of the first day to the last minute of the last day.
    func contains(_ date: Date, calendar: Calendar) -> Bool {
        let after = calendar.date(byAdding: .day, value: 1, to: end) ?? end
        return date >= start && date < after
    }

    // The range just before this one, with the same number of days.
    func previous(calendar: Calendar) -> ReportRange {
        let count = dayCount(calendar: calendar)
        let last = calendar.date(byAdding: .day, value: -1, to: start) ?? start
        let first = calendar.date(byAdding: .day, value: 1 - count, to: last) ?? last
        return ReportRange(start: first, end: last, calendar: calendar)
    }
}
