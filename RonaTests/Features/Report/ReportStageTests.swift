//
//  ReportStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Rona

struct ReportStageTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func date(_ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
    }

    private struct FixedQuest: QuestSource {
        func quest(on date: Date) -> Quest { Quest(id: "circle", title: "Lingkaran") }
    }

    private actor Fake: GalleryRepository, StatsRepository {
        var list: [Painting]
        var stats: [Painting.ID: SessionStats]
        var failing = false
        var statsReads = 0

        init(_ list: [Painting], stats: [Painting.ID: SessionStats] = [:], failing: Bool = false) {
            self.list = list
            self.stats = stats
            self.failing = failing
        }

        func paintings() async throws -> [Painting] {
            if failing { throw GalleryStoreError.notFound(UUID()) }
            return list
        }
        func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
        func save(_ painting: Painting, png: Data) async throws {}
        func delete(id: Painting.ID) async throws {}
        func stats(for id: Painting.ID) async throws -> SessionStats? {
            statsReads += 1
            return stats[id]
        }
        func save(_ stats: SessionStats, for id: Painting.ID) async throws {}
    }

    private func stage(_ fake: Fake) -> ReportStage {
        ReportStage(gallery: fake, stats: fake, quests: FixedQuest(), calendar: calendar, today: date(8))
    }

    @Test func startsOnTodayAndLoadsItsReport() async throws {
        let today = Painting(templateID: "circle", paintedAt: date(8, hour: 9))
        var s = SessionStats()
        s.romDegrees = [.left: 70]
        let stage = stage(Fake([today], stats: [today.id: s]))

        await stage.load()

        #expect(stage.phase == .ready)
        #expect(stage.isDayReady)
        let report = stage.report
        #expect(report.paintings == [today])
        #expect(report.questDone)
        #expect(report.stats?.highestROM == [.left: 70])
    }

    @Test func choosingAnotherDayLoadsThatDaysStatsOnce() async {
        let other = Painting(paintedAt: date(3))
        var s = SessionStats()
        s.gripCycles = [.right: 2]
        let fake = Fake([other], stats: [other.id: s])
        let stage = stage(fake)
        await stage.load()

        stage.select(date(3, hour: 20))
        #expect(stage.isDayReady == false)
        await stage.loadSelectedDay()
        await stage.loadSelectedDay()

        #expect(stage.isDayReady)
        #expect(stage.report.stats?.gripCycles == [.right: 2])
        #expect(await fake.statsReads == 1)
    }

    @Test func paintingMadeByTouchHasNoStats() async {
        let touch = Painting(paintedAt: date(8, hour: 10))
        let stage = stage(Fake([touch]))
        await stage.load()
        #expect(stage.report.paintings == [touch])
        #expect(stage.report.stats == nil)
    }

    @Test func marksTheDaysOfTheShownMonthAndMovesBetweenMonths() async {
        let nov = Painting(paintedAt: date(8))
        let dec = Painting(paintedAt: calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 9))!)
        let stage = stage(Fake([nov, dec]))
        await stage.load()

        #expect(stage.markedDays == [calendar.startOfDay(for: date(8))])
        stage.shiftMonth(by: 1)
        #expect(stage.markedDays.count == 1)
        #expect(stage.markedDays != [calendar.startOfDay(for: date(8))])
        stage.shiftMonth(by: -1)
        #expect(stage.markedDays == [calendar.startOfDay(for: date(8))])
    }

    @Test func failureShowsTheFailedPhase() async {
        let stage = stage(Fake([], failing: true))
        await stage.load()
        #expect(stage.phase == .failed)
    }
}
