//
//  PDFRomBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The highest the child lifted each arm to the side, in degrees: left in blue and right in orange, side by side on a white box.
struct PDFRomBox: View {
    let degrees: [Side: Double]

    var body: some View {
        PDFBox(title: "ROM Tertinggi", spacing: 4, stretches: true) {
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: pdfPx(24)) {
                column(.left)
                column(.right)
            }
        }
    }

    private func column(_ side: Side) -> some View {
        let isLeft = side == .left
        return VStack(alignment: .leading, spacing: 0) {
            Text(isLeft ? "Kiri" : "Kanan")
                .font(ReportFonts.font(pdfPx(28), .semibold))
                .foregroundStyle(ReportColors.slate)
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .font(ReportFonts.font(pdfPx(52), .semibold))
                .foregroundStyle(isLeft ? ReportColors.blueText : ReportColors.orangeText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
