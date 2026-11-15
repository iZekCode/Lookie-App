//
//  MonthGridTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct MonthGridTests {
    private var calendar: Calendar {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test func novemberStartsOnASundayAfterSixEmptyBoxesWhenWeeksStartOnMonday() {
        let grid = MonthGrid(month: date(2026, 11, 15), calendar: calendar)
        #expect(grid.cells.prefix(6).allSatisfy { $0 == nil })
        #expect(grid.cells.compactMap { $0 }.count == 30)
        #expect(grid.cells.count == 36)
        #expect(grid.cells[6] != nil)
        #expect(calendar.component(.day, from: grid.cells[6]!) == 1)
    }

    @Test func monthThatStartsOnMondayHasNoEmptyBoxes() {
        let grid = MonthGrid(month: date(2026, 6, 10), calendar: calendar)
        #expect(grid.cells.first! != nil)
        #expect(grid.cells.count == 30)
    }

    @Test func leapFebruaryHasTwentyNineDays() {
        let grid = MonthGrid(month: date(2028, 2, 10), calendar: calendar)
        #expect(grid.cells.compactMap { $0 }.count == 29)
    }

    @Test func weekdayNamesStartOnMonday() {
        let grid = MonthGrid(month: date(2026, 11, 1), calendar: calendar)
        #expect(grid.weekdays.count == 7)
        #expect(grid.weekdays.first?.lowercased().hasPrefix("sen") == true)
        #expect(grid.weekdays.last?.lowercased().hasPrefix("min") == true)
    }
}
