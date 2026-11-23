//
//  PDFNumberBox.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// One big number with its unit under a title on a white box of the painting PDF, like the play time or the line accuracy.
struct PDFNumberBox: View {
    let title: LocalizedStringKey
    let value: [StatCard.Part]

    var body: some View {
        PDFBox(title: title, spacing: 24, stretches: true) {
            HStack(alignment: .firstTextBaseline, spacing: pdfPx(20)) {
                ForEach(value) { part in
                    Text(part.text)
                        .font(ReportFonts.font(pdfPx(part.isUnit ? 28 : 72), .semibold))
                        .foregroundStyle(part.isUnit ? ReportColors.slate : ReportColors.blueText)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity)
        }
    }
}
