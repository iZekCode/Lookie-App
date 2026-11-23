//
//  PDFDominanceBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// Which hand did more of the painting: under the title, two big percentages with their names over one bar split between left (blue) and right (orange).
struct PDFDominanceBox: View {
    let dominance: [Side: Double]

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        PDFBox(title: "Aktivitas Tangan", spacing: 10, stretches: true) {
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFonts.font(pdfPx(28)))
                    .foregroundStyle(ReportColors.gray)
            } else {
                HStack(alignment: .bottom) {
                    value(percent.left, label: "Kiri", color: ReportColors.blueText, alignment: .leading)
                    Spacer()
                    value(percent.right, label: "Kanan", color: ReportColors.orangeText, alignment: .trailing)
                }
                bar
            }
        }
    }

    private var bar: some View {
        let left = dominance[.left] ?? 0, right = dominance[.right] ?? 0
        return GeometryReader { proxy in
            let gap = pdfPx(8)
            let room = max(0, proxy.size.width - gap)
            HStack(spacing: gap) {
                Capsule().fill(ReportColors.blue).frame(width: max(left > 0 ? pdfPx(8) : 0, room * left))
                Capsule().fill(ReportColors.orange).frame(width: max(right > 0 ? pdfPx(8) : 0, room * right))
            }
        }
        .frame(height: pdfPx(8))
        .accessibilityHidden(true)
    }

    private func value(_ percent: Int, label: LocalizedStringKey, color: Color, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: pdfPx(6)) {
                Text("\(percent)").font(ReportFonts.font(pdfPx(52), .bold))
                Text("%").font(ReportFonts.font(pdfPx(34), .semibold))
            }
            Text(label).font(ReportFonts.font(pdfPx(28), .semibold))
        }
        .foregroundStyle(color)
    }
}
