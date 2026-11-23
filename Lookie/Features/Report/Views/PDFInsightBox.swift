//
//  PDFInsightBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// What the numbers mean for a parent, on a soft orange box like the screen's note: a bulb and a title, then a few short paragraphs each under its own small heading.
struct PDFInsightBox: View {
    let title: LocalizedStringKey
    var radius: CGFloat = 20
    let lines: [ReportInsightText.Line]

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: pdfPx(radius), style: .continuous)
        VStack(alignment: .leading, spacing: pdfPx(20)) {
            HStack(spacing: pdfPx(14)) {
                Image(systemName: "lightbulb")
                    .font(ReportFonts.font(pdfPx(32), .medium))
                    .accessibilityHidden(true)
                Text(title).font(ReportFonts.font(pdfPx(32), .bold))
            }
            if lines.isEmpty {
                Text("Belum ada data gerakan untuk dibaca.")
                    .font(ReportFonts.font(pdfPx(28)))
            }
            VStack(alignment: .leading, spacing: pdfPx(24)) {
                ForEach(lines) { line in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(line.title).font(ReportFonts.font(pdfPx(28), .semibold))
                        Text(line.text)
                            .font(ReportFonts.font(pdfPx(28)))
                            .lineSpacing(pdfPx(6))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .foregroundStyle(ReportColors.orangeText)
        .padding(.horizontal, pdfPx(32))
        .padding(.vertical, pdfPx(24))
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(shape.fill(ReportColors.orangeSoft))
        .overlay(shape.stroke(ReportColors.orangeEdge, lineWidth: pdfPx(1.5)))
    }
}
