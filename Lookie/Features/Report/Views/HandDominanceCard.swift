//
//  HandDominanceCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// Which hand did more of the painting, as two big percentages over one bar split between left and right.
struct HandDominanceCard: View {
    @Environment(\.reportScale) private var scale
    let dominance: [Side: Double]
    @State private var explaining = false

    private var left: Double { dominance[.left] ?? 0 }
    private var right: Double { dominance[.right] ?? 0 }
    private var percent: DominancePercent { DominancePercent(dominance: dominance) }
    private var insight: DominanceInsight? { DominanceInsight(dominance: dominance) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8 * scale) {
                ReportHeading(title: "Tangan dominan")
                    .foregroundStyle(.white)
                Button { explaining = true } label: {
                    Image(decorative: "reportInfo").renderingMode(.template).resizable().scaledToFit()
                        .frame(width: 24 * scale, height: 24 * scale)
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Apa itu tangan dominan")
                .popover(isPresented: $explaining) {
                    Text("Tangan yang lebih sering dipakai")
                        .font(ReportFont.make(22 * scale))
                        .padding(20 * scale)
                        .frame(width: 420 * scale)
                }
            }
            Spacer(minLength: 16 * scale)
            if dominance.isEmpty {
                Text("Belum ada data")
                    .font(ReportFont.make(34 * scale))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 100 * scale)
            } else {
                numbers
                if let insight {
                    ReportInsightNote(text: ReportInsightText.dominance(insight), onDark: true)
                        .padding(.top, 24 * scale)
                }
            }
        }
        .padding(24 * scale)
        .frame(maxWidth: .infinity, minHeight: 310 * scale, maxHeight: .infinity, alignment: .topLeading)
        .background {
            ZStack {
                shape.fill(ReportPalette.green)
                    .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 3 * scale, y: 4 * scale)
                glow
                    .clipShape(shape)
                    .allowsHitTesting(false)
            }
        }
    }

    // The Figma glow grows with the card, so a wide card gets the same look as the narrow one (917 wide in the design), kept at its bottom right corner.
    private var glow: some View {
        GeometryReader { proxy in
            let grow = max(1, proxy.size.width / (917 * scale))
            Image(decorative: "reportDominanceGlow").resizable().scaledToFill()
                .frame(width: 1141.546 * grow * scale, height: 656.487 * grow * scale)
                .offset(x: 224.546 * grow * scale, y: 238.25 * grow * scale)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottomTrailing)
        }
    }

    private var numbers: some View {
        let labelSize: CGFloat = 34
        return VStack(spacing: 24 * scale) {
            HStack(alignment: .bottom) {
                value(percent.left, label: "Kiri", size: labelSize, alignment: .leading)
                Spacer()
                value(percent.right, label: "Kanan", size: labelSize, alignment: .trailing)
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
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Kiri \(percent.left)%, kanan \(percent.right)%"))
    }

    private func value(_ percent: Int, label: LocalizedStringKey, size: CGFloat, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 8 * scale) {
            Text("\(percent)%")
                .font(ReportFont.make(72 * scale))
                .foregroundStyle(.white)
            Text(label)
                .font(ReportFont.make(size * scale))
                .foregroundStyle(.white)
        }
    }
}
