//
//  PDFDailyPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The PDF of one day's activity: no pictures, only the day's numbers, what they mean, and the list of paintings.
struct PDFDailyPage: View {
    let day: Date
    // All the day's paintings, oldest first, with their stats when they have any.
    let sessions: [(painting: Painting, stats: SessionStats?)]
    let calendar: Calendar
    let now: Date

    private var summary: ActivitySummary {
        ActivitySummary(sessions: sessions.compactMap { item in item.stats.map { PaintingSession(painting: item.painting, stats: $0) } })
    }

    var body: some View {
        PDFPage(now: now, calendar: calendar) { pageContent }
    }

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            ReportHeading(title: "Laporan Aktivitas Menggambar – \(PDFFormat.date(day, calendar: calendar))", size: 20)
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)
            let summary = summary
            HStack(alignment: .top, spacing: 10) {
                PDFStatBox(icon: "reportController32", title: "Jumlah lukisan",
                           value: [.init(text: "\(sessions.count)"), .init(text: String(localized: "Lukisan"), isUnit: true)])
                PDFStatBox(icon: "reportClock", title: "Total durasi", value: duration(summary.duration))
                PDFDominanceBox(dominance: summary.dominance)
                    .frame(width: 215)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 10) {
                PDFHeatmapBox(cells: summary.heatmap)
                    .frame(width: 235)
                PDFRomBox(degrees: summary.romDegrees, stacked: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            PDFInsightBox(lines: ReportInsightText.lines(for: summary))
            if sessions.count <= PDFSessionListBox.inlineLimit {
                PDFSessionListBox(items: items, calendar: calendar)
            }
        }
    }

    var items: [PDFSessionListBox.Item] {
        sessions.enumerated().map { PDFSessionListBox.Item(number: $0.offset + 1, at: $0.element.painting.paintedAt, duration: $0.element.stats?.duration) }
    }

    private func duration(_ seconds: TimeInterval) -> [StatCard.Part] {
        guard let minutes = PDFFormat.minutes(seconds) else { return [.init(text: "—")] }
        return [.init(text: "\(minutes)"), .init(text: String(localized: "Menit"), isUnit: true)]
    }
}
