//
//  PDFDominanceBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// Which hand did more of the painting, as two big percentages over one bar split between left and right.
struct PDFDominanceBox: View {
    let dominance: [Side: Double]
    // True when the box sits in a row and should be as tall as its neighbours.
    var stretches = true

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        PDFBox(title: "Tangan dominan", stretches: stretches) {
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFont.make(14))
                    .foregroundStyle(ReportPalette.gray)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    value(percent.left, label: "Kiri", alignment: .leading)
                    Spacer()
                    value(percent.right, label: "Kanan", alignment: .trailing)
                }
                bar
            }
        }
    }

    private var bar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(ReportPalette.lime)
                Capsule().fill(ReportPalette.green).frame(width: proxy.size.width * CGFloat(percent.left) / 100)
                Rectangle().fill(Color.white).frame(width: 1.5).position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    private func value(_ percent: Int, label: LocalizedStringKey, alignment: HorizontalAlignment) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if alignment == .leading { name(label) }
            Text("\(percent)%")
                .font(ReportFont.make(22))
                .foregroundStyle(.black)
            if alignment == .trailing { name(label) }
        }
    }

    private func name(_ label: LocalizedStringKey) -> some View {
        Text(label)
            .font(ReportFont.make(12))
            .foregroundStyle(ReportPalette.gray)
    }
}
