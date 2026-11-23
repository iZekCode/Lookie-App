//
//  ActivitySummaryTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ActivitySummaryTests {
    private func session(_ edit: (inout SessionStats) -> Void) -> PaintingSession {
        var stats = SessionStats()
        edit(&stats)
        return PaintingSession(painting: Painting(paintedAt: Date(timeIntervalSince1970: 0)), stats: stats)
    }

    @Test func noSessionsGivesAnEmptySummary() {
        let summary = ActivitySummary(sessions: [])
        #expect(summary.duration == 0)
        #expect(summary.dominance.isEmpty)
        #expect(summary.romDegrees.isEmpty)
        #expect(summary.heatmap == nil)
        #expect(summary.sideHeatmaps.isEmpty)
        #expect(summary.pathAccuracy == nil)
    }

    @Test func lineAccuracyIsTheAverageOverThePaintingsThatHaveOne() {
        let summary = ActivitySummary(sessions: [session { $0.pathAccuracy = 0.6 }, session { $0.pathAccuracy = 0.8 }, session { $0.duration = 30 }])
        let accuracy = summary.pathAccuracy ?? -1
        #expect(abs(accuracy - 0.7) < 0.0001)
        #expect(ActivitySummary(sessions: [session { $0.duration = 30 }]).pathAccuracy == nil)
    }

    @Test func durationIsTheAverageOfThePaintings() {
        let summary = ActivitySummary(sessions: [session { $0.duration = 60 }, session { $0.duration = 90 }])
        #expect(summary.duration == 75)
    }

    @Test func onePaintingKeepsItsOwnNumbers() {
        let summary = ActivitySummary(sessions: [session { $0.duration = 60; $0.pinchSeconds = [.left: 10, .right: 30]; $0.romDegrees = [.left: 90, .right: 120] }])
        #expect(summary.duration == 60)
        #expect(summary.dominance[.left] == 0.25)
        #expect(summary.dominance[.right] == 0.75)
        #expect(summary.romDegrees == [.left: 90, .right: 120])
    }

    @Test func dominanceIsTheAverageOfThePaintingsShares() {
        let summary = ActivitySummary(sessions: [session { $0.pinchSeconds = [.left: 10, .right: 30] },
                                                 session { $0.pinchSeconds = [.left: 30, .right: 30] }])
        #expect(summary.dominance[.left] == 0.375)
        #expect(summary.dominance[.right] == 0.625)
    }

    @Test func aLongPaintingDoesNotOutweighAShortOneInTheDominance() {
        let summary = ActivitySummary(sessions: [session { $0.pinchSeconds = [.left: 100] }, session { $0.pinchSeconds = [.right: 1] }])
        #expect(summary.dominance[.left] == 0.5)
        #expect(summary.dominance[.right] == 0.5)
    }

    @Test func aPaintingWithoutFistTimeIsLeftOutOfTheDominance() {
        let summary = ActivitySummary(sessions: [session { $0.pinchSeconds = [.left: 10, .right: 30] }, session { $0.duration = 50 }])
        #expect(summary.dominance[.left] == 0.25)
        #expect(summary.dominance[.right] == 0.75)
    }

    @Test func romIsTheAverageOfEachHandOverThePaintingsThatMeasuredIt() {
        let summary = ActivitySummary(sessions: [session { $0.romDegrees = [.left: 90, .right: 120] },
                                                 session { $0.romDegrees = [.left: 110] }])
        #expect(summary.romDegrees == [.left: 100, .right: 120])
    }

    @Test func heatmapsAverageCellByCell() throws {
        let summary = ActivitySummary(sessions: [session { $0.heatmap[0] = 100; $0.sideHeatmaps = [.left: $0.heatmap] },
                                                 session { $0.heatmap[0] = 250; $0.sideHeatmaps = [.left: $0.heatmap] }])
        #expect(try #require(summary.heatmap)[0] == 1.75)
        #expect(try #require(summary.sideHeatmaps[.left])[0] == 1.75)
        #expect(summary.sideHeatmaps[.right] == nil)
    }

    @Test func aSessionWithoutSideHeatmapsStillCountsForTheWholeHeatmap() throws {
        let summary = ActivitySummary(sessions: [session { $0.heatmap[0] = 100 }])
        #expect(try #require(summary.heatmap)[0] == 1)
        #expect(summary.sideHeatmaps.isEmpty)
    }
}
