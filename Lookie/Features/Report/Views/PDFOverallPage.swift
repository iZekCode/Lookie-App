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

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Laporan Aktivitas Keseluruhan")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(ReportColors.ink)
                Text(periodTitle)
                    .font(.system(size: 11))
                    .foregroundStyle(ReportColors.gray)
            }
            // Like the overall screen: the dominance ring on the left and the three number cards under each other on the right.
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
