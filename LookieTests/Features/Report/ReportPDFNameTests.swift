//
//  ReportPDFNameTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReportPDFNameTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func at(_ day: Int, hour: Int = 9, minute: Int = 5) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
    }

    @Test func paintingNameHasTheMinute() {
        #expect(ReportPDFName.painting(at: at(12), calendar: calendar) == "Lookie-Laporan-Lukisan-2026-11-12-0905.pdf")
    }

    @Test func severalPaintingsNameHasTheCountAndTheDay() {
        #expect(ReportPDFName.paintings(count: 3, on: at(3), calendar: calendar) == "Lookie-Laporan-3-Lukisan-2026-11-03.pdf")
    }

    @Test func overallNameHasBothEnds() {
        let range = ReportRange(start: at(2), end: at(8), calendar: calendar)
        #expect(ReportPDFName.overall(range, calendar: calendar) == "Lookie-Laporan-Keseluruhan-2026-11-02-sampai-2026-11-08.pdf")
    }

    @Test func overallNameOfOneDayHasNoEnd() {
        let range = ReportRange(start: at(2), end: at(2, hour: 20), calendar: calendar)
        #expect(ReportPDFName.overall(range, calendar: calendar) == "Lookie-Laporan-Keseluruhan-2026-11-02.pdf")
    }

    @Test func namesUseTheReportsTimeZoneNotTheDevices() {
        let lateEvening = calendar.date(from: DateComponents(year: 2026, month: 11, day: 12, hour: 23, minute: 30))!
        #expect(ReportPDFName.paintings(count: 2, on: lateEvening, calendar: calendar).hasSuffix("2026-11-12.pdf"))
    }
}
