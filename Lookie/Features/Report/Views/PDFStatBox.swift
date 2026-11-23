//
//  PDFStatBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One number of the overall PDF on a soft blue box, like the screen's number cards: a title over a big value with its unit.
struct PDFStatBox: View {
    let title: LocalizedStringKey
    let value: [StatCard.Part]

    var body: some View {
        PDFBox(title: title, tint: .blue, radius: 32, padding: 16, spacing: 10, stretches: true) {
            HStack(alignment: .firstTextBaseline, spacing: pdfPx(20)) {
                ForEach(value) { part in
                    Text(part.text)
                        .font(ReportFonts.font(pdfPx(part.isUnit ? 28 : 46), .semibold))
                        .foregroundStyle(part.isUnit ? ReportColors.gray : ReportColors.blueText)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }
}
