//
//  ReportInsightTextTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReportInsightTextTests {
    private let columns = SessionStats.heatmapColumns
    private let rows = SessionStats.heatmapRows

    private func box(columns cols: Range<Int>, rows rs: Range<Int>) -> [Double] {
        var cells = [Double](repeating: 0, count: columns * rows)
        for row in rs { for col in cols { cells[row * columns + col] = 1 } }
        return cells
    }

    private var everywhere: [Double] { box(columns: 0..<columns, rows: 0..<rows) }

    @Test func goodPaintingStartsWithBagus() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [.left: 0.4, .right: 0.6]))
        let text = ReportInsightText.heatmap(insight)
        #expect(text.hasPrefix(String(localized: "Bagus!")))
    }

    @Test func aClearLeadSaysWhatHappenedWithoutBagus() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [.left: 0.35, .right: 0.65]))
        #expect(!ReportInsightText.heatmap(insight).hasPrefix(String(localized: "Bagus!")))
    }

    @Test func aFocusedHandGetsATipInsteadOfBagus() throws {
        let spot = box(columns: 14..<18, rows: 8..<12)
        let insight = try #require(HeatmapInsight(cells: [.left: spot, .right: everywhere], dominance: [:]))
        let text = ReportInsightText.heatmap(insight)
        #expect(!text.hasPrefix(String(localized: "Bagus!")))
        #expect(text.contains("\n"))
    }

    @Test func oneHandAloneAsksForTheOther() throws {
        let insight = try #require(HeatmapInsight(cells: [.right: everywhere], dominance: [:]))
        let text = ReportInsightText.heatmap(insight)
        #expect(text.contains(String(localized: "Tangan kiri").lowercased()))
        #expect(!text.hasPrefix(String(localized: "Bagus!")))
    }

    @Test func theTextNeverStartsWithAHandLabel() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [:]))
        let text = ReportInsightText.heatmap(insight)
        #expect(!text.hasPrefix(String(localized: "Tangan kanan") + ":"))
    }
}
