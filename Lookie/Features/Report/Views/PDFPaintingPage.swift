//
//  PDFPaintingPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The one-page PDF of a painting, or of several paintings: the pictures large in the middle (smaller the more there are), then the numbers and what they mean; with several paintings the numbers are the average of them.
struct PDFPaintingPage: View {
    typealias Item = (painting: Painting, image: CGImage?, session: PaintingSession?)

    // In the order they are shown; never empty.
    let items: [Item]
    let calendar: Calendar
    let now: Date

    // The paintings that have movement stats; those made by touch have none.
    private var sessions: [PaintingSession] { items.compactMap(\.session) }
    private var several: Bool { items.count > 1 }

    var body: some View {
        PDFPage(now: now, calendar: calendar) { pageContent }
    }

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            titleBlock
            PDFBox(stretches: true) {
                PDFPictureGrid(images: items.map(\.image))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(minHeight: 200)
            if !sessions.isEmpty {
                let summary = ActivitySummary(sessions: sessions)
                // The play time and the arm lift share a row; the hand dominance has a row of its own, so none of them is squeezed small.
                HStack(alignment: .top, spacing: 10) {
                    PDFStatBox(icon: "reportController32", title: several ? "Rata-rata waktu bermain" : "Total waktu bermain", value: duration(summary.duration))
                        .frame(width: 170)
                    PDFRomBox(degrees: summary.romDegrees)
                }
                .fixedSize(horizontal: false, vertical: true)
                PDFDominanceBox(dominance: summary.dominance, stretches: false)
                PDFInsightBox(lines: ReportInsightText.lines(for: summary))
            } else {
                PDFBox {
                    Text(several ? "Belum ada data gerakan. Lukisan-lukisan ini dibuat dengan sentuhan." : "Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(ReportColors.gray)
                }
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Laporan Lukisan")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(ReportColors.ink)
            Text(verbatim: subtitle)
                .font(.system(size: 11))
                .foregroundStyle(ReportColors.gray)
        }
    }

    private var subtitle: String {
        guard let first = items.first?.painting else { return "" }
        let date = PDFFormat.date(first.paintedAt, calendar: calendar)
        guard several else { return "\(date) · \(PDFFormat.time(first.paintedAt, calendar: calendar))" }
        let average = sessions.count == items.count
            ? String(localized: "Rata-rata dari \(items.count) lukisan")
            : String(localized: "Rata-rata dari \(sessions.count) lukisan yang punya data gerakan (\(items.count) dipilih)")
        return "\(average) · \(date)"
    }

    private func duration(_ seconds: TimeInterval) -> [StatCard.Part] {
        guard let minutes = PDFFormat.minutes(seconds) else { return [.init(text: "—")] }
        return [.init(text: "\(minutes)"), .init(text: String(localized: "Menit"), isUnit: true)]
    }
}
