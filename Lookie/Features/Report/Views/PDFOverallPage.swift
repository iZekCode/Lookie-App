//
//  PDFOverallPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The PDF of a whole date range, laid out like the overall page: the four number blocks, hand dominance and the ROM chart, then what they mean.
struct PDFOverallPage: View {
    let words: OverallReportWords
    let periodTitle: String
    let now: Date

    private var overall: OverallReport { words.overall }

    var body: some View {
        PDFPage(now: now, calendar: words.calendar) { pageContent }
    }

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                ReportHeading(title: "Laporan Aktivitas Keseluruhan", size: 22)
                    .foregroundStyle(.black)
                Text(periodTitle)
                    .font(.system(size: 11))
                    .foregroundStyle(ReportPalette.gray)
            }
            HStack(alignment: .top, spacing: 10) {
                ForEach(words.items) { item in
                    PDFStatBox(icon: item.icon, title: item.title, value: item.value, note: item.note, caption: item.caption)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            PDFDominanceBox(dominance: overall.dominance, stretches: false)
            PDFRomChart(points: overall.romSeries, oneDay: overall.range.dayCount(calendar: words.calendar) == 1)
            PDFInsightBox(lines: ReportInsightText.lines(for: overall))
        }
    }
}
