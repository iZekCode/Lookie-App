//
//  PaintingCalendarTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct PaintingCalendarTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func date(_ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    private func painting(_ month: Int, _ day: Int, hour: Int = 12, template: String? = nil, deleted: Bool = false) -> Painting {
        Painting(templateID: template, paintedAt: date(month, day, hour: hour), deletedAt: deleted ? Date() : nil)
    }

    @Test func paintingsOnADayAreNewestFirst() {
        let early = painting(11, 3, hour: 8)
        let late = painting(11, 3, hour: 20)
        let other = painting(11, 4)
        #expect([early, other, late].paintings(on: date(11, 3, hour: 0), calendar: calendar) == [late, early])
    }

    @Test func lateNightAndEarlyMorningBelongToTheirOwnLocalDays() {
        let night = painting(11, 3, hour: 23)
        let morning = painting(11, 4, hour: 0)
        #expect([night, morning].paintings(on: date(11, 3), calendar: calendar) == [night])
        #expect([night, morning].paintings(on: date(11, 4), calendar: calendar) == [morning])
    }

    @Test func daysWithPaintingsStayInsideTheMonth() {
        let list = [painting(10, 31), painting(11, 1, hour: 1), painting(11, 1, hour: 22), painting(11, 30), painting(12, 1)]
        let days = list.daysWithPaintings(in: date(11, 15), calendar: calendar)
        #expect(days == [calendar.startOfDay(for: date(11, 1)), calendar.startOfDay(for: date(11, 30))])
    }

    @Test func savedTemplateIDsSkipBareCanvasAndDuplicates() {
        let list = [painting(11, 1, template: "circle"), painting(11, 2, template: "circle"),
                    painting(11, 3, template: "star"), painting(11, 4)]
        #expect(list.savedTemplateIDs == ["circle", "star"])
    }

    @Test func deletedPaintingsNeverCount() {
        let gone = painting(11, 1, template: "circle", deleted: true)
        #expect([gone].paintings(on: date(11, 1), calendar: calendar).isEmpty)
        #expect([gone].daysWithPaintings(in: date(11, 1), calendar: calendar).isEmpty)
        #expect([gone].savedTemplateIDs.isEmpty)
    }

    private struct FixedQuest: QuestSource {
        func quest(on date: Date) -> Quest { Quest(id: "circle", title: "Lingkaran") }
    }

    @Test func questDaysAreTheDaysTheQuestTemplateWasPainted() {
        let list = [painting(11, 1, template: "circle"), painting(11, 2, template: "star"), painting(11, 3)]
        #expect(list.questDays(source: FixedQuest(), calendar: calendar) == [calendar.startOfDay(for: date(11, 1))])
    }
}
