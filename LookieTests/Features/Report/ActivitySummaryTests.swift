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
    }

    @Test func durationAddsUp() {
        let summary = ActivitySummary(sessions: [session { $0.duration = 60 }, session { $0.duration = 90 }])
        #expect(summary.duration == 150)
    }

    @Test func dominanceIsTheShareOfAllFistTime() {
        let summary = ActivitySummary(sessions: [session { $0.pinchSeconds = [.left: 10, .right: 30] },
                                                 session { $0.pinchSeconds = [.left: 30, .right: 30] }])
        #expect(summary.dominance[.left] == 0.4)
        #expect(summary.dominance[.right] == 0.6)
    }

    @Test func romKeepsTheHighestOfEachHand() {
        let summary = ActivitySummary(sessions: [session { $0.romDegrees = [.left: 90, .right: 120] },
                                                 session { $0.romDegrees = [.left: 100] }])
        #expect(summary.romDegrees == [.left: 100, .right: 120])
    }

    @Test func heatmapsAddUpCellByCell() throws {
        let summary = ActivitySummary(sessions: [session { $0.heatmap[0] = 100; $0.sideHeatmaps = [.left: $0.heatmap] },
                                                 session { $0.heatmap[0] = 250; $0.sideHeatmaps = [.left: $0.heatmap] }])
        #expect(try #require(summary.heatmap)[0] == 3.5)
        #expect(try #require(summary.sideHeatmaps[.left])[0] == 3.5)
        #expect(summary.sideHeatmaps[.right] == nil)
    }

    @Test func aSessionWithoutSideHeatmapsStillCountsForTheWholeHeatmap() throws {
        let summary = ActivitySummary(sessions: [session { $0.heatmap[0] = 100 }])
        #expect(try #require(summary.heatmap)[0] == 1)
        #expect(summary.sideHeatmaps.isEmpty)
    }
}
