//
//  DailyQuestSourceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct DailyQuestSourceTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private let origin = QuestDay(year: 1970, month: 1, day: 1)
    private let launch = QuestDay(year: 2026, month: 11, day: 15)

    private func pool(_ count: Int, grownTo more: Int? = nil, on day: QuestDay? = nil) -> QuestPool {
        let ids = (0..<(more ?? count)).map { "t\($0)" }
        var releases = [QuestPool.Release(version: 1, firstDay: origin, count: count)]
        if let more, let day { releases.append(.init(version: 2, firstDay: day, count: more)) }
        return QuestPool(ids: ids, releases: releases)
    }

    private static let golden: [Int: String] = [
        0: "tpl-gurita", 1: "tpl-hati", 2: "tpl-awan",
        20765: "turtle", 20766: "reach", 20767: "quest-ice-cream", 20768: "tpl-istana",
        20769: "tpl-apel", 20770: "zigzag", 21000: "tpl-matahari", 25000: "tpl-gurita",
    ]

    // MARK: Determinism

    @Test func sameDayGivesTheSameQuestAllDay() {
        let source = DailyQuestSource(calendar: calendar)
        let morning = source.quest(on: date(2026, 11, 15, hour: 0, minute: 5))
        let night = source.quest(on: date(2026, 11, 15, hour: 23, minute: 55))
        #expect(morning == night)
    }

    @Test func twoSourcesAgreeSoEveryChildGetsTheSameQuest() {
        let first = DailyQuestSource(calendar: calendar)
        let second = DailyQuestSource(calendar: calendar)
        for offset in 0..<400 {
            let day = QuestDay(ordinal: launch.ordinal + offset)
            #expect(first.questID(on: day) == second.questID(on: day))
        }
    }

    @Test func questDoesNotDependOnTimeZoneOfTheDeviceOnlyOnTheLocalDate() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        var losAngeles = Calendar(identifier: .gregorian)
        losAngeles.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let noonJakarta = DailyQuestSource(calendar: calendar).quest(on: date(2026, 11, 15))
        let noonUTC = DailyQuestSource(calendar: utc)
            .quest(on: utc.date(from: DateComponents(year: 2026, month: 11, day: 15, hour: 12))!)
        let noonLA = DailyQuestSource(calendar: losAngeles)
            .quest(on: losAngeles.date(from: DateComponents(year: 2026, month: 11, day: 15, hour: 12))!)
        #expect(noonJakarta == noonUTC)
        #expect(noonUTC == noonLA)
    }

    @Test func questUsesLocalMidnight() {
        let source = DailyQuestSource(calendar: calendar)
        let late = source.quest(on: date(2026, 11, 15, hour: 23, minute: 30))
        let early = source.quest(on: date(2026, 11, 16, hour: 0, minute: 30))
        #expect(late != early)
    }

    @Test func questIsAKnownTemplateWithItsTitle() {
        let source = DailyQuestSource(calendar: calendar)
        for offset in 0..<100 {
            let quest = source.quest(on: date(2026, 11, 15).addingTimeInterval(Double(offset) * 86_400))
            let design = TemplateCatalog.design(id: quest.id)
            #expect(design != nil)
            #expect(quest.title == design?.title)
        }
    }

    @Test func goldenPicksStayPutAcrossReleases() {
        // If these change, every child's calendar stars change with them, so the hash must never be touched.
        let source = DailyQuestSource(calendar: calendar)
        for (ordinal, id) in Self.golden {
            #expect(source.questID(on: QuestDay(ordinal: ordinal)) == id, "day \(ordinal)")
        }
    }

    // MARK: Never the same as yesterday

    @Test func neverEqualToYesterdayOverTwentyYears() {
        let source = DailyQuestSource(calendar: calendar)
        var previous = source.questID(on: QuestDay(ordinal: launch.ordinal - 1))
        for offset in 0..<7_300 {
            let today = source.questID(on: QuestDay(ordinal: launch.ordinal + offset))
            #expect(today != previous, "repeat on day \(offset)")
            previous = today
        }
    }

    @Test func neverEqualToYesterdayForAnyPoolSize() {
        for count in [2, 3, 4, 5, 10, 39, 40, 41, 100] {
            let source = DailyQuestSource(calendar: calendar, pool: pool(count))
            var previous = source.questID(on: QuestDay(ordinal: 20_000))
            for offset in 1..<1_500 {
                let today = source.questID(on: QuestDay(ordinal: 20_000 + offset))
                #expect(today != previous, "pool \(count), day \(offset)")
                previous = today
            }
        }
    }

    @Test func everyTemplateComesUpEventually() {
        let source = DailyQuestSource(calendar: calendar)
        let seen = Set((0..<3_000).map { source.questID(on: QuestDay(ordinal: launch.ordinal + $0)) })
        #expect(seen == Set(QuestPool.current.ids))
    }

    @Test func picksAreSpreadOutRatherThanClumped() {
        let source = DailyQuestSource(calendar: calendar)
        var counts: [String: Int] = [:]
        for offset in 0..<3_900 { counts[source.questID(on: QuestDay(ordinal: launch.ordinal + offset)), default: 0] += 1 }
        // 3,900 days over 59 templates: each should appear about 66 times.
        #expect(counts.count == 59)
        #expect(counts.values.allSatisfy { (33...100).contains($0) })
    }

    // MARK: Pool grows by appending

    @Test func appendingToThePoolNeverChangesEarlierDays() {
        let release = QuestDay(year: 2027, month: 3, day: 1)
        let before = DailyQuestSource(calendar: calendar, pool: pool(39))
        let after = DailyQuestSource(calendar: calendar, pool: pool(39, grownTo: 45, on: release))
        for ordinal in (release.ordinal - 800)..<release.ordinal {
            #expect(before.questID(on: QuestDay(ordinal: ordinal)) == after.questID(on: QuestDay(ordinal: ordinal)))
        }
    }

    @Test func newTemplatesJoinTheDrawOnlyFromTheReleaseDay() {
        let release = QuestDay(year: 2027, month: 3, day: 1)
        let grown = DailyQuestSource(calendar: calendar, pool: pool(39, grownTo: 45, on: release))
        let newIDs = Set((39..<45).map { "t\($0)" })
        let early = (release.ordinal - 600)..<release.ordinal
        #expect(early.allSatisfy { !newIDs.contains(grown.questID(on: QuestDay(ordinal: $0))) })
        let later = Set((0..<1_500).map { grown.questID(on: QuestDay(ordinal: release.ordinal + $0)) })
        #expect(newIDs.isSubset(of: later))
    }

    @Test func neverEqualToYesterdayAcrossAReleaseDay() {
        for offset in 0..<20 {
            let release = QuestDay(ordinal: 20_800 + offset)
            let source = DailyQuestSource(calendar: calendar, pool: pool(39, grownTo: 60, on: release))
            #expect(source.questID(on: release) != source.questID(on: QuestDay(ordinal: release.ordinal - 1)))
        }
    }
}
