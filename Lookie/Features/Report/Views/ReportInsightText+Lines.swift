//
//  ReportInsightText+Lines.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The paragraphs of a PDF report's insight box, each with its heading.
extension ReportInsightText {
    struct Line: Identifiable, Equatable {
        let title: String
        let text: String

        var id: String { title }
    }

    // For one painting or one day: how the hands were shared, where they painted, how high the arms went.
    static func lines(for summary: ActivitySummary) -> [Line] {
        var lines: [Line] = []
        if let insight = DominanceInsight(dominance: summary.dominance) {
            lines.append(Line(title: String(localized: "Aktivitas Tangan"), text: dominance(insight)))
        }
        if !summary.sideHeatmaps.isEmpty {
            let text = HeatmapInsight(cells: summary.sideHeatmaps, dominance: summary.dominance).map(heatmap)
                ?? ((summary.heatmap ?? []).reduce(0, +) > 0 ? heatmapTooShort : nil)
            if let text { lines.append(Line(title: String(localized: "Area gerakan"), text: text)) }
        }
        if let insight = RomInsight(degrees: summary.romDegrees) {
            lines.append(Line(title: String(localized: "Jangkauan lengan"), text: rom(insight)))
        }
        return lines
    }

    // For a date range: how the hands were shared, the highest arm lift of the range, and how each arm's lift changed over the days.
    static func lines(for overall: OverallReport) -> [Line] {
        var lines: [Line] = []
        if let insight = DominanceInsight(dominance: overall.dominance) {
            lines.append(Line(title: String(localized: "Aktivitas Tangan"), text: dominance(insight)))
        }
        guard let best = RomInsight(degrees: OverallReport.bestRom(of: overall.romSeries)) else { return lines }
        lines.append(Line(title: String(localized: "Jangkauan lengan"), text: rom(best)))
        var trends = 0
        for side in [Side.right, .left] {
            guard let trend = RomTrendInsight(points: overall.romSeries, side: side) else { continue }
            let title = side == .left ? String(localized: "Perkembangan lengan kiri") : String(localized: "Perkembangan lengan kanan")
            lines.append(Line(title: title, text: romTrend(trend, side: side)))
            trends += 1
        }
        if trends == 0 { lines.append(Line(title: String(localized: "Perkembangan lengan"), text: romTrendTooShort)) }
        return lines
    }
}
