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
    @State private var shown: Side?

    private var left: Double { dominance[.left] ?? 0 }
    private var right: Double { dominance[.right] ?? 0 }
    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        ReportCard(padding: 28) {
            VStack(alignment: .leading, spacing: 20 * scale) {
                HStack(spacing: 12 * scale) {
                    Image(systemName: "hand.raised")
                        .scaledFont(size: 34 * scale, weight: .regular)
                        .accessibilityHidden(true)
                    Text("Tangan dominan")
                        .scaledFont(size: 34 * scale, weight: .semibold)
                        .accessibilityAddTraits(.isHeader)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").scaledFont(size: 26 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.gray)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu tangan dominan")
                    .popover(isPresented: $explaining) {
                        Text("Tangan yang lebih sering dipakai")
                            .scaledFont(size: 22 * scale)
                            .padding(20 * scale)
                            .frame(width: 420 * scale)
                    }
                }
                .foregroundStyle(ReportColors.ink)
                if dominance.isEmpty {
                    Text("Belum ada data")
                        .scaledFont(size: 32 * scale, weight: .medium)
                        .foregroundStyle(ReportColors.gray)
                        .frame(maxWidth: .infinity, minHeight: 100 * scale)
                } else {
                    numbers
                }
            }
        }
    }

    private var numbers: some View {
        VStack(spacing: 14 * scale) {
            HStack(alignment: .bottom) {
                value(percent.left, label: "Kiri", color: ReportColors.blueText, alignment: .leading)
                Spacer()
                value(percent.right, label: "Kanan", color: ReportColors.orangeText, alignment: .trailing)
            }
            GeometryReader { proxy in
                let room = max(0, proxy.size.width - 10 * scale)
                HStack(spacing: 10 * scale) {
                    segment(.left, share: left, room: room)
                    segment(.right, share: right, room: room)
                }
            }
            .frame(height: 16 * scale)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Kiri \(percent.left)%, kanan \(percent.right)%"))
        .zIndex(1)
    }

    // One part of the bar: the pointer or a tap on it shows the box with the hand's name and share, under the bar.
    private func segment(_ side: Side, share: Double, room: CGFloat) -> some View {
        Capsule().fill(side == .left ? ReportColors.blue : ReportColors.orange)
            .frame(width: max(share > 0 ? 8 * scale : 0, room * share))
            .opacity(shown == nil || shown == side ? 1 : 0.45)
            .overlay(alignment: side == .left ? .bottomLeading : .bottomTrailing) {
                if shown == side {
                    Color.clear.frame(width: 0, height: 0)
                        .overlay(alignment: side == .left ? .topLeading : .topTrailing) {
                            DominanceTip(side: side, percent: side == .left ? percent.left : percent.right)
                                .fixedSize()
                        }
                        .offset(y: 14 * scale)
                }
            }
            .contentShape(Rectangle().inset(by: -14 * scale))
            .onHover { inside in
                if inside { shown = side } else if shown == side { shown = nil }
            }
            .onTapGesture { shown = shown == side ? nil : side }
    }

    private func value(_ percent: Int, label: LocalizedStringKey, color: Color, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6 * scale) {
                Text("\(percent)").scaledFont(size: 84 * scale, weight: .medium)
                Text("%").scaledFont(size: 46 * scale, weight: .medium)
            }
            .foregroundStyle(color)
            Text(label)
                .scaledFont(size: 32 * scale, weight: .regular)
                .foregroundStyle(ReportColors.ink)
        }
    }
}
