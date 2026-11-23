//
//  PDFOverallPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The PDF of a whole date range, laid out like the overall page: the hand dominance ring beside the three number cards, the ROM chart, then what they mean.
struct PDFOverallPage: View {
    let words: OverallReportWords
    let periodTitle: String
    let now: Date

    private var overall: OverallReport { words.overall }

    var body: some View {
        PDFPage(now: now, calendar: words.calendar) { pageContent }
    }

    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Laporan Aktivitas Keseluruhan")
                    .font(ReportFonts.font(22, .bold))
                    .foregroundStyle(ReportColors.ink)
                Text(periodTitle)
                    .font(ReportFonts.font(11))
                    .foregroundStyle(ReportColors.gray)
            }
            HStack(alignment: .top, spacing: 10) {
                PDFDominanceDonutBox(dominance: overall.dominance)
                VStack(spacing: 8) {
                    ForEach(words.items.prefix(3)) { item in
                        PDFStatBox(icon: item.icon, title: item.title, value: item.value)
                    }
                }
                .frame(width: 215)
            }
            .fixedSize(horizontal: false, vertical: true)
            PDFRomChart(points: overall.romSeries, oneDay: overall.range.dayCount(calendar: words.calendar) == 1)
            PDFInsightBox(lines: ReportInsightText.lines(for: overall))
        }
    }
}
