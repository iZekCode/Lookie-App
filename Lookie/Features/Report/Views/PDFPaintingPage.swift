//
//  PDFPaintingPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The one-page PDF of a single painting: the picture large in the middle, its numbers and what they mean below.
struct PDFPaintingPage: View {
    let painting: Painting
    let image: CGImage?
    // Nil for a painting made by touch.
    let session: PaintingSession?
    let calendar: Calendar
    let now: Date

    var body: some View {
        PDFPage(now: now, calendar: calendar) { pageContent }
    }

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            titleBlock
            picture.frame(minHeight: 200)
            if let session {
                let summary = ActivitySummary(sessions: [session])
                HStack(alignment: .top, spacing: 10) {
                    PDFStatBox(icon: "reportController32", title: "Durasi bermain", value: duration(summary.duration))
                        .frame(width: 130)
                    PDFDominanceBox(dominance: summary.dominance)
                    PDFRomBox(degrees: summary.romDegrees)
                }
                .fixedSize(horizontal: false, vertical: true)
                PDFInsightBox(lines: ReportInsightText.lines(for: summary))
            } else {
                PDFBox {
                    Text("Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(ReportPalette.gray)
                }
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            ReportHeading(title: "Laporan Lukisan", size: 24)
                .foregroundStyle(.black)
            Text(verbatim: "\(PDFFormat.date(painting.paintedAt, calendar: calendar)) · \(PDFFormat.time(painting.paintedAt, calendar: calendar))")
                .font(.system(size: 11))
                .foregroundStyle(ReportPalette.gray)
        }
    }

    private var picture: some View {
        PDFBox(stretches: true) {
            ZStack {
                if let image {
                    Image(decorative: image, scale: 1).resizable().scaledToFit()
                } else {
                    Text("Gambar tidak ditemukan")
                        .font(ReportFont.make(14))
                        .foregroundStyle(ReportPalette.gray)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func duration(_ seconds: TimeInterval) -> [StatCard.Part] {
        guard let minutes = PDFFormat.minutes(seconds) else { return [.init(text: "—")] }
        return [.init(text: "\(minutes)"), .init(text: String(localized: "Menit"), isUnit: true)]
    }
}
