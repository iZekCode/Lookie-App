//
//  PDFDominanceBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// Which hand did more of the painting, as two big percentages over one bar split between left (blue) and right (orange).
struct PDFDominanceBox: View {
    let dominance: [Side: Double]
    // True when the box sits in a row and should be as tall as its neighbours.
    var stretches = true

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        PDFBox(title: "Tangan dominan", stretches: stretches) {
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(.system(size: 12))
                    .foregroundStyle(ReportColors.gray)
            } else {
                HStack(alignment: .firstTextBaseline) {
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
            let room = max(0, proxy.size.width - 5)
            HStack(spacing: 5) {
                Capsule().fill(ReportColors.blue).frame(width: max(left > 0 ? 4 : 0, room * left))
                Capsule().fill(ReportColors.orange).frame(width: max(right > 0 ? 4 : 0, room * right))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    private func value(_ percent: Int, label: LocalizedStringKey, color: Color, alignment: HorizontalAlignment) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if alignment == .leading { name(label) }
            Text("\(percent)%")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(color)
            if alignment == .trailing { name(label) }
        }
    }

    private func name(_ label: LocalizedStringKey) -> some View {
        Text(label)
            .font(.system(size: 11))
            .foregroundStyle(ReportColors.gray)
    }
}
