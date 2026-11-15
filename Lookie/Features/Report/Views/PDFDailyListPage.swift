//
//  PDFDailyListPage.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The second sheet of a busy day's PDF: the list of all its paintings, which would not fit under the day's numbers.
struct PDFDailyListPage: View {
    let day: Date
    let items: [PDFSessionListBox.Item]
    let calendar: Calendar
    let now: Date

    var body: some View {
        PDFPage(now: now, calendar: calendar) { pageContent }
    }

    // Everything under the letterhead, apart so a test can measure that it fits the sheet.
    var pageContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            ReportHeading(title: "Laporan Aktivitas Menggambar – \(PDFFormat.date(day, calendar: calendar))", size: 20)
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)
            PDFSessionListBox(items: items, calendar: calendar, maxItems: PDFSessionListBox.pageLimit)
        }
    }
}
