//
//  PDFInsightBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// What the numbers mean for a parent, a few short paragraphs each under its own small heading.
struct PDFInsightBox: View {
    let lines: [ReportInsightText.Line]

    var body: some View {
        PDFBox(title: "Insight untuk orang tua") {
            if lines.isEmpty {
                Text("Belum ada data gerakan untuk dibaca.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(ReportPalette.gray)
            }
            ForEach(lines) { line in
                VStack(alignment: .leading, spacing: 2) {
                    Text(line.title)
                        .font(ReportFont.make(13))
                        .foregroundStyle(ReportPalette.green)
                    Text(line.text)
                        .font(.system(size: 10))
                        .foregroundStyle(.black)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
