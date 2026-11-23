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
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [.left: 0.46, .right: 0.54]))
        let text = ReportInsightText.heatmap(insight)
        #expect(text.hasPrefix(String(localized: "Bagus!")))
    }

    @Test func aClearLeadSaysWhatHappenedWithoutBagus() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [.left: 0.35, .right: 0.65]))
        #expect(!ReportInsightText.heatmap(insight).hasPrefix(String(localized: "Bagus!")))
    }

    @Test func aLeadFromFiftyFivePercentIsNotBagus() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [.left: 0.45, .right: 0.55]))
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

    @Test func leftHandAloneAsksForTheRight() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere], dominance: [:]))
        let text = ReportInsightText.heatmap(insight)
        #expect(text.contains(String(localized: "Tangan kanan").lowercased()))
    }

    @Test func theTextNeverStartsWithAHandLabel() throws {
        let insight = try #require(HeatmapInsight(cells: [.left: everywhere, .right: everywhere], dominance: [:]))
        let text = ReportInsightText.heatmap(insight)
        #expect(!text.hasPrefix(String(localized: "Tangan kanan") + ":"))
    }

    @Test func aStrongHandSuggestsTheOtherHand() {
        #expect(ReportInsightText.dominance(.strong(.right)) == String(localized: "Anak lebih sering menggunakan tangan kanan saat melukis. Selanjutnya, bisa ajak anak mencoba melukis dengan tangan kiri juga ya."))
        #expect(ReportInsightText.dominance(.strong(.left)) == String(localized: "Anak lebih sering menggunakan tangan kiri saat melukis. Selanjutnya, bisa ajak anak mencoba melukis dengan tangan kanan juga ya."))
    }

    @Test func balancedHandsStartWithBagus() {
        #expect(ReportInsightText.dominance(.balanced).hasPrefix(String(localized: "Bagus!")))
    }

    @Test func noHandSaysNothingWasRecorded() {
        let lines = ReportInsightText.lines(for: overall(rom: []))
        #expect(lines.first?.text == ReportInsightText.dominanceNoActivity)
    }

    @Test func everyArmLevelHasItsOwnSentence() throws {
        let texts = try [60.0, 100, 140, 160].map { try ReportInsightText.rom(#require(RomInsight(degrees: [.right: $0]))) }
        #expect(Set(texts).count == 4)
        #expect(texts.allSatisfy { !$0.isEmpty })
    }

    @Test func aLimitedLiftComesBeforeOneArmBeingHigher() throws {
        let limited = try #require(RomInsight(degrees: [.right: 60]))
        let apart = try #require(RomInsight(degrees: [.left: 40, .right: 80]))
        #expect(apart.level == .limited)
        #expect(apart.higher == .right)
        #expect(ReportInsightText.rom(apart) == ReportInsightText.rom(limited))
    }

    @Test func oneArmBeingHigherComesBeforeTheLevel() throws {
        let apart = try #require(RomInsight(degrees: [.left: 100, .right: 140]))
        let alone = try #require(RomInsight(degrees: [.right: 140]))
        #expect(ReportInsightText.rom(apart) != ReportInsightText.rom(alone))
        #expect(ReportInsightText.rom(apart) == String(localized: "Lengan kanan anak terangkat lebih tinggi dibandingkan lengan kiri. Yuk, ajak anak melukis di bagian atas kanvas menggunakan lengan kiri juga."))
    }

    // MARK: Overall lines

    private func overall(rom: [Double]) -> OverallReport {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 12))!
        let paintings = rom.indices.map { Painting(paintedAt: calendar.date(byAdding: .day, value: $0, to: start)!) }
        var stats: [Painting.ID: SessionStats] = [:]
        for (painting, degrees) in zip(paintings, rom) {
            var s = SessionStats()
            s.romDegrees = [.right: degrees]
            stats[painting.id] = s
        }
        let range = ReportRange(start: start, end: calendar.date(byAdding: .day, value: 10, to: start)!, calendar: calendar)
        return OverallReport(range: range, paintings: paintings, stats: stats, compareWithPrevious: false, calendar: calendar)
    }

    @Test func theOverallInsightsStartWithTheHighestLiftOfTheRange() {
        let lines = ReportInsightText.lines(for: overall(rom: [80, 90, 100, 110, 120, 140]))
        #expect(lines.map(\.title).contains(String(localized: "Jangkauan lengan")))
        #expect(lines.first { $0.title == String(localized: "Jangkauan lengan") }?.text == ReportInsightText.rom(RomInsight(degrees: [.right: 140])!))
        #expect(lines.map(\.title).contains(String(localized: "Perkembangan lengan kanan")))
    }

    @Test func tooFewDaysSaysSoInsteadOfATrend() {
        let lines = ReportInsightText.lines(for: overall(rom: [100, 120]))
        #expect(lines.last?.text == ReportInsightText.romTrendTooShort)
        #expect(!lines.map(\.title).contains(String(localized: "Perkembangan lengan kanan")))
    }

    @Test func noArmMeasuredGivesNoArmLines() {
        let lines = ReportInsightText.lines(for: overall(rom: []))
        #expect(!lines.map(\.title).contains(String(localized: "Jangkauan lengan")))
        #expect(!lines.map(\.text).contains(ReportInsightText.romTrendTooShort))
    }
}
