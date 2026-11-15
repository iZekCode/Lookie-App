//
//  PaintingSessionReportTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct PaintingSessionReportTests {
    private func session(_ edit: (inout SessionStats) -> Void) -> PaintingSession {
        var stats = SessionStats()
        edit(&stats)
        return PaintingSession(painting: Painting(paintedAt: Date(timeIntervalSince1970: 0)), stats: stats)
    }

    @Test func dominanceIsEachHandsShareOfFistTime() {
        let one = session { $0.pinchSeconds = [.left: 30, .right: 70] }
        #expect(one.dominance[.left] == 0.3)
        #expect(one.dominance[.right] == 0.7)
    }

    @Test func dominanceIsEmptyWhenNoFistTime() {
        #expect(session { _ in }.dominance.isEmpty)
    }

    @Test func dominanceWithOneHandGivesThatHandAll() {
        let one = session { $0.pinchSeconds = [.right: 12] }
        #expect(one.dominance == [.right: 1])
    }

    @Test func heatmapOfBothHandsDividesHundredthsBy100() throws {
        let one = session { $0.heatmap[0] = 250 }
        let cells = try #require(one.heatmap(side: nil))
        #expect(cells[0] == 2.5)
        #expect(cells.count == SessionStats.heatmapColumns * SessionStats.heatmapRows)
    }

    @Test func heatmapOfOneHandUsesTheSideHeatmap() throws {
        var left = [UInt16](repeating: 0, count: SessionStats.heatmapColumns * SessionStats.heatmapRows)
        left[5] = 100
        let one = session { $0.sideHeatmaps = [.left: left] }
        let cells = try #require(one.heatmap(side: .left))
        #expect(cells[5] == 1)
        #expect(one.heatmap(side: .right) == nil)
    }

    @Test func heatmapOfAMissingHandIsNil() {
        #expect(session { _ in }.heatmap(side: .left) == nil)
    }
}
