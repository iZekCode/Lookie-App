//
//  GalleryDayTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct GalleryDayTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func painting(day: Int, hour: Int, template: String? = nil) -> Painting {
        let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
        return Painting(templateID: template, paintedAt: date)
    }

    @Test func nothingMakesNoDays() {
        #expect(GalleryDay.group([], calendar: calendar).isEmpty)
    }

    @Test func paintingsOfOneDayShareASection() {
        let a = painting(day: 3, hour: 14), b = painting(day: 3, hour: 9)
        let days = GalleryDay.group([a, b], calendar: calendar)

        #expect(days.count == 1)
        #expect(days[0].tiles.map(\.id) == [a.id, b.id])
    }

    @Test func newestDayComesFirstAndOrderInsideADayIsKept() {
        let new1 = painting(day: 5, hour: 15), new2 = painting(day: 5, hour: 8), old = painting(day: 2, hour: 20)
        let days = GalleryDay.group(GalleryOrder.shown([old, new2, new1]), calendar: calendar)

        #expect(days.map(\.tiles.count) == [2, 1])
        #expect(days[0].tiles.map(\.id) == [new1.id, new2.id])
        #expect(days[1].tiles.map(\.id) == [old.id])
        #expect(days[0].day > days[1].day)
    }

    @Test func aDayStartsAtMidnightOfTheCalendar() {
        let late = painting(day: 4, hour: 23)
        let day = GalleryDay.group([late], calendar: calendar)[0].day

        #expect(day == calendar.startOfDay(for: late.paintedAt))
        #expect(calendar.component(.hour, from: day) == 0)
    }

    @Test func lateNightAndEarlyMorningAreDifferentDays() {
        let night = painting(day: 4, hour: 23), morning = painting(day: 5, hour: 0)
        #expect(GalleryDay.group([morning, night], calendar: calendar).count == 2)
    }

    @Test func tilesKeepTheirStar() {
        let starred = painting(day: 3, hour: 10, template: "cat"), plain = painting(day: 3, hour: 9)
        let tiles = GalleryDay.group([starred, plain], calendar: calendar)[0].tiles
        #expect(tiles.map(\.hasStar) == [true, false])
    }
}
