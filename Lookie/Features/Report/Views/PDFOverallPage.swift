//
//  PDFOverallPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The PDF of a whole date range, laid out like the overall page: what it means on top, the hand activity ring beside the three number cards, then the ROM chart.
struct PDFOverallPage: View {
    let words: OverallReportWords
    let periodTitle: String
    let now: Date

    private var overall: OverallReport { words.overall }

    var body: some View {
        PDFPage(now: now, calendar: words.calendar) { pageContent }
    }

    var pageContent: some View {
        VStack(alignment: .leading, spacing: pdfPx(25)) {
            VStack(alignment: .leading, spacing: pdfPx(8)) {
                Text("Hasil Aktivitas")
                    .font(ReportFonts.font(pdfPx(48), .bold))
                    .foregroundStyle(ReportColors.navy)
                Text(periodTitle)
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.slate)
            }
            PDFInsightBox(title: "Ringkasan", lines: ReportInsightText.lines(for: overall))
            HStack(alignment: .top, spacing: pdfPx(30)) {
                PDFDominanceDonutBox(dominance: overall.dominance)
                VStack(spacing: pdfPx(32)) {
                    ForEach(words.items.prefix(3)) { item in
                        PDFStatBox(title: item.title, value: item.value)
                    }
                }
                .frame(width: pdfPx(347))
            }
            VStack(alignment: .leading, spacing: pdfPx(10)) {
                PDFRomChart(points: overall.romSeries, oneDay: overall.range.dayCount(calendar: words.calendar) == 1)
                PDFFootnote()
            }
        }
    }
}
