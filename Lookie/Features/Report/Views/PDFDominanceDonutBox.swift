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
        PDFBox(title: "Tangan Dominan", stretches: true) {
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFonts.font(12))
                    .foregroundStyle(ReportColors.gray)
            } else {
                HStack(spacing: 18) {
                    ring
                    VStack(alignment: .leading, spacing: 10) {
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
        return ZStack {
            Circle().stroke(ReportColors.orange, lineWidth: 16)
            Circle().trim(from: 0, to: left / total)
                .stroke(ReportColors.blue, lineWidth: 16)
                .rotationEffect(.degrees(-90))
        }
        .padding(8)
        .frame(width: 112, height: 112)
        .accessibilityHidden(true)
    }

    private func legend(_ title: LocalizedStringKey, _ value: Int, dot: Color, text: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Circle().fill(dot).frame(width: 8, height: 8)
                Text(title).font(ReportFonts.font(11)).foregroundStyle(ReportColors.gray)
            }
            Text("\(value)%")
                .font(ReportFonts.font(24, .medium))
                .foregroundStyle(text)
        }
    }
}
