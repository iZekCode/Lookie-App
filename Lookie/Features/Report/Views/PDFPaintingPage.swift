//
//  PDFPaintingPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The one-page PDF of one painting: the picture beside the heatmap, then the numbers and what they mean. Several paintings give several pages, one each.
struct PDFPaintingPage: View {
    let painting: Painting
    let image: CGImage?
    let session: PaintingSession?
    let calendar: Calendar
    let now: Date

    var body: some View {
        PDFPage(now: now, calendar: calendar) { pageContent }
    }

    var pageContent: some View {
        let summary = ActivitySummary(sessions: [session].compactMap { $0 })
        return VStack(alignment: .leading, spacing: 0) {
            titleBlock
                .padding(.top, pdfPx(8))
            HStack(spacing: pdfPx(32)) {
                PDFBox(title: "Lukisan", spacing: 12, stretches: true) {
                    picture
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: pdfPx(594), height: pdfPx(370))
                heatmapBox(summary.heatmap)
                    .frame(width: pdfPx(639), height: pdfPx(370))
            }
            .padding(.top, pdfPx(28))
            if session != nil {
                HStack(alignment: .top, spacing: pdfPx(25)) {
                    PDFNumberBox(title: "Waktu Bermain", value: duration(summary.duration))
                    PDFNumberBox(title: "Ketepatan Garis", value: accuracy(summary.pathAccuracy))
                    PDFRomBox(degrees: summary.romDegrees)
                }
                .frame(height: pdfPx(200))
                .padding(.top, pdfPx(24))
                PDFDominanceBox(dominance: summary.dominance)
                    .frame(height: pdfPx(200))
                    .padding(.top, pdfPx(20))
                PDFInsightBox(title: "Catatan", radius: 32, lines: ReportInsightText.lines(for: summary))
                    .padding(.top, pdfPx(24))
                PDFFootnote()
                    .padding(.top, pdfPx(20))
            } else {
                PDFBox {
                    Text("Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                        .font(ReportFonts.font(pdfPx(28)))
                        .foregroundStyle(ReportColors.gray)
                }
                .padding(.top, pdfPx(32))
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: pdfPx(2)) {
            Text("Hasil Lukisan")
                .font(ReportFonts.font(pdfPx(52), .bold))
                .foregroundStyle(ReportColors.navy)
            Text(verbatim: subtitle)
                .font(ReportFonts.font(pdfPx(28)))
                .foregroundStyle(ReportColors.slate)
        }
    }

    // Where the hands painted on the canvas, on a thin-bordered box with its own title like the other cards.
    private func heatmapBox(_ cells: [Double]?) -> some View {
        PDFBox(title: "Heatmap", spacing: 12, stretches: true) {
            if let cells, let image = HeatmapImage.smooth(cells: cells, tint: nil, scale: 16) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: pdfPx(10), style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Text("Belum ada data")
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.gray)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var subtitle: String {
        "\(PDFFormat.date(painting.paintedAt, calendar: calendar)) · \(PDFFormat.time(painting.paintedAt, calendar: calendar))"
    }

    // The painting keeps its own shape inside its card.
    @ViewBuilder private var picture: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: pdfPx(10), style: .continuous))
        } else {
            Text("Gambar tidak ditemukan")
                .font(ReportFonts.font(pdfPx(24)))
                .foregroundStyle(ReportColors.gray)
                .multilineTextAlignment(.center)
        }
    }

    private func accuracy(_ share: Double?) -> [StatCard.Part] {
        guard let share else { return [.init(text: "—")] }
        return [.init(text: "\(Int((min(max(share, 0), 1) * 100).rounded()))"), .init(text: "%", isUnit: true)]
    }

    private func duration(_ seconds: TimeInterval) -> [StatCard.Part] {
        guard let minutes = PDFFormat.minutes(seconds) else { return [.init(text: "—")] }
        return [.init(text: "\(minutes)"), .init(text: String(localized: "Menit"), isUnit: true)]
    }
}
