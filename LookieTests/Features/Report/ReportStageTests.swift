//
//  ReportStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReportStageTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private func date(_ day: Int, month: Int = 11, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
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
        ReportStage(gallery: fake, stats: fake, calendar: calendar, today: date(8))
    }

    private func stats(duration: TimeInterval) -> SessionStats {
        var s = SessionStats()
        s.duration = duration
        return s
    }

    @Test func startsOnTodayInDailyModeAndSelectsTheNewestPainting() async {
        let early = Painting(paintedAt: date(8, hour: 9)), late = Painting(paintedAt: date(8, hour: 15))
        let s = stage(Fake([early, late], stats: [early.id: stats(duration: 100), late.id: stats(duration: 200)]))
        await s.load()
        #expect(s.phase == .ready)
        #expect(s.mode == .daily)
        #expect(s.day == calendar.startOfDay(for: date(8)))
        #expect(s.selectedPaintingID == late.id)
        #expect(s.selectedSession?.stats.duration == 200)
        #expect(s.isDayReady)
    }

    @Test func pdfItemsAreTheTickedPaintingsOfTheDayOldestFirstWithTheirStats() async {
        let early = Painting(paintedAt: date(8, hour: 9)), middle = Painting(paintedAt: date(8, hour: 12)), late = Painting(paintedAt: date(8, hour: 15))
        let other = Painting(paintedAt: date(7, hour: 10))
        let s = stage(Fake([early, middle, late, other], stats: [early.id: stats(duration: 100), late.id: stats(duration: 200)]))
        await s.load()
        let items = s.pdfItems(for: [late.id, early.id, middle.id, other.id])
        #expect(items.map(\.painting.id) == [early.id, middle.id, late.id])
        #expect(items.map { $0.session?.stats.duration } == [100, nil, 200])
        #expect(s.pdfItems(for: [middle.id]).map(\.painting.id) == [middle.id])
        #expect(s.pdfItems(for: []).isEmpty)
    }

    @Test func selectingADayShowsItsPaintingsAndTheNewestOne() async {
        let a = Painting(paintedAt: date(5, hour: 9)), b = Painting(paintedAt: date(5, hour: 16))
        let s = stage(Fake([a, b, Painting(paintedAt: date(8))]))
        await s.load()
        await s.selectDay(date(5))
        #expect(s.dayPaintings.map(\.id) == [b.id, a.id])
        #expect(s.selectedPaintingID == b.id)
        #expect(s.isDayReady)
    }

    @Test func anEmptyDayHasNoSelection() async {
        let s = stage(Fake([Painting(paintedAt: date(8))]))
        await s.load()
        await s.selectDay(date(3))
        #expect(s.dayPaintings.isEmpty)
        #expect(s.selectedPaintingID == nil)
        #expect(s.selectedSession == nil)
    }

    @Test func selectingAPaintingChangesTheSession() async {
        let a = Painting(paintedAt: date(8, hour: 9)), b = Painting(paintedAt: date(8, hour: 15))
        let s = stage(Fake([a, b], stats: [a.id: stats(duration: 100), b.id: stats(duration: 200)]))
        await s.load()
        s.selectPainting(a.id)
        #expect(s.selectedSession?.stats.duration == 100)
    }

    @Test func aTouchPaintingIsSelectableButHasNoSession() async {
        let touch = Painting(paintedAt: date(8))
        let s = stage(Fake([touch]))
        await s.load()
        #expect(s.selectedPaintingID == touch.id)
        #expect(s.selectedSession == nil)
    }

    @Test func statsAreReadOnlyOncePerPainting() async {
        let a = Painting(paintedAt: date(8)), b = Painting(paintedAt: date(5))
        let fake = Fake([a, b], stats: [a.id: stats(duration: 1), b.id: stats(duration: 2)])
        let s = stage(fake)
        await s.load()
        await s.selectDay(date(5))
        await s.selectDay(date(8))
        await s.selectDay(date(5))
        #expect(await fake.statsReads == 2)
    }

    @Test func overallWeekBuildsAReportWithTheWeekRange() async {
        let s = stage(Fake([Painting(paintedAt: date(3)), Painting(paintedAt: date(6)), Painting(paintedAt: date(1, month: 10))]))
        await s.load()
        await s.setMode(.overall)
        #expect(s.mode == .overall)
        #expect(s.preset == .week)
        #expect(s.range.dayCount(calendar: calendar) == 7)
        #expect(s.overall?.sessionCount == 2)
        #expect(s.isRangeReady)
    }

    @Test func theAllPresetReachesBackToTheOldestPaintingWithoutAComparison() async {
        let s = stage(Fake([Painting(paintedAt: date(3)), Painting(paintedAt: date(1, month: 10))]))
        await s.load()
        await s.setMode(.overall)
        await s.selectPreset(.all)
        #expect(s.overall?.sessionCount == 2)
        #expect(s.overall?.sessionChange == nil)
    }

    @Test func aCustomRangeClearsThePreset() async {
        let s = stage(Fake([Painting(paintedAt: date(3)), Painting(paintedAt: date(6))]))
        await s.load()
        await s.setMode(.overall)
        await s.selectRange(start: date(6), end: date(2))
        #expect(s.preset == nil)
        #expect(s.range.start == calendar.startOfDay(for: date(2)))
        #expect(s.overall?.sessionCount == 2)
    }

    @Test func switchingToOverallBeforeTheLoadFinishesStillShowsThePaintings() async {
        let s = stage(Fake([Painting(paintedAt: date(3)), Painting(paintedAt: date(6))]))
        await s.setMode(.overall)
        await s.load()
        #expect(s.overall?.sessionCount == 2)
    }

    @Test func aFailingGalleryGivesTheFailedPhase() async {
        let s = stage(Fake([], failing: true))
        await s.load()
        #expect(s.phase == .failed)
    }
}
