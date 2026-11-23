//
//  PDFDominanceDonutBox.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI

// Which hand did more of the painting over the whole range, as a ring with the left (blue) and right (orange) share beside it, like the overall screen.
struct PDFDominanceDonutBox: View {
    let dominance: [Side: Double]

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        PDFBox(radius: 32, padding: 28, stretches: true) {
            Text("Aktivitas Tangan")
                .font(ReportFonts.font(pdfPx(34), .bold))
                .foregroundStyle(ReportColors.ink)
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.gray)
            } else {
                HStack(spacing: pdfPx(60)) {
                    Spacer(minLength: 0)
                    ring
                    VStack(alignment: .leading, spacing: pdfPx(28)) {
                        legend("Kiri", percent.left, dot: ReportColors.blue, text: ReportColors.blueText)
                        legend("Kanan", percent.right, dot: ReportColors.orange, text: ReportColors.orangeText)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxHeight: .infinity)
            }
        }
    }

    private var ring: some View {
        let left = dominance[.left] ?? 0, right = dominance[.right] ?? 0
        let total = max(left + right, 0.0001)
        let width = pdfPx(36)
        return ZStack {
            Circle().stroke(ReportColors.orange, lineWidth: width)
            Circle().trim(from: 0, to: left / total)
                .stroke(ReportColors.blue, lineWidth: width)
                .rotationEffect(.degrees(-90))
        }
        .padding(width / 2)
        .frame(width: pdfPx(330), height: pdfPx(330))
        .accessibilityHidden(true)
    }

    private func legend(_ title: LocalizedStringKey, _ value: Int, dot: Color, text: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: pdfPx(16)) {
                Circle().fill(dot).frame(width: pdfPx(16), height: pdfPx(16))
                Text(title).font(ReportFonts.font(pdfPx(28), .semibold))
            }
            HStack(alignment: .firstTextBaseline, spacing: pdfPx(8)) {
                Text("\(value)").font(ReportFonts.font(pdfPx(72), .bold))
                Text("%").font(ReportFonts.font(pdfPx(34), .semibold))
            }
        }
        .foregroundStyle(text)
    }
}
