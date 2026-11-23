//
//  PDFInsightBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// What the numbers mean for a parent, on a soft orange box like the screen's "Catatan": a few short paragraphs each under its own small heading.
struct PDFInsightBox: View {
    let lines: [ReportInsightText.Line]

    var body: some View {
        PDFBox(title: "Insight untuk orang tua", tint: .orange) {
            if lines.isEmpty {
                Text("Belum ada data gerakan untuk dibaca.")
                    .font(ReportFonts.font(10.5))
                    .foregroundStyle(ReportColors.orangeText)
            }
            ForEach(lines) { line in
                VStack(alignment: .leading, spacing: 2) {
                    Text(line.title)
                        .font(ReportFonts.font(11, .semibold))
                    Text(line.text)
                        .font(ReportFonts.font(10))
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(ReportColors.orangeText)
            }
        }
    }
}
