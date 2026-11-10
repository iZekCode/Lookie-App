//
//  HandDominanceCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// Which hand did more of the painting, as two big percentages over one bar split between left and right.
struct HandDominanceCard: View {
    enum Style {
        case daily, overall
    }

    @Environment(\.reportScale) private var scale
    let dominance: [Side: Double]
    let style: Style

    private var left: Double { dominance[.left] ?? 0 }
    private var right: Double { dominance[.right] ?? 0 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        VStack(alignment: .leading, spacing: 60 * scale) {
            HStack(spacing: 16 * scale) {
                Image("reportHand").resizable().scaledToFit().frame(width: 32 * scale, height: 32 * scale)
                Text("Tangan Dominan")
                    .font(ReportFont.make(34 * scale, .bold))
                    .foregroundStyle(.white)
            }
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFont.make(34 * scale))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 100 * scale)
            } else {
                numbers
            }
        }
        .padding(24 * scale)
        .frame(maxWidth: .infinity, minHeight: (style == .daily ? 310 : 299) * scale, alignment: .topLeading)
        .background {
            ZStack(alignment: .bottomTrailing) {
                ReportPalette.green
                if style == .daily {
                    Image("reportDominanceGlow").resizable().scaledToFill().frame(width: 1142 * scale, height: 656 * scale)
                        .offset(x: 230 * scale, y: 110 * scale)
                }
            }
        }
        .clipShape(shape)
    }

    private var numbers: some View {
        let labelSize: CGFloat = style == .daily ? 34 : 22
        return VStack(spacing: 24 * scale) {
            HStack(alignment: .bottom) {
                value(left, label: "Kiri", size: labelSize, alignment: .leading)
                Spacer()
                value(right, label: "Kanan", size: labelSize, alignment: .trailing)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white)
                    Capsule().fill(ReportPalette.lime).frame(width: proxy.size.width * left)
                    VStack(spacing: 4 * scale) {
                        Text("50%").font(ReportFont.make(22 * scale)).foregroundStyle(.white)
                        Rectangle().fill(.clear).frame(width: 1, height: 52 * scale)
                            .overlay(alignment: .top) {
                                Rectangle().stroke(.white, style: StrokeStyle(lineWidth: 1, dash: [3, 3])).frame(width: 1)
                            }
                    }
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2 - 20 * scale)
                }
            }
            .frame(height: 21 * scale)
        }
    }

    private func value(_ share: Double, label: LocalizedStringKey, size: CGFloat, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 8 * scale) {
            Text("\(Int((share * 100).rounded()))%")
                .font(ReportFont.make(72 * scale))
                .foregroundStyle(.white)
            Text(label)
                .font(ReportFont.make(size * scale))
                .foregroundStyle(.white)
        }
    }
}
