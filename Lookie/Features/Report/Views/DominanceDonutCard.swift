//
//  DominanceDonutCard.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// Which hand did more of the painting over the whole range, as a ring with the left and right share beside it.
struct DominanceDonutCard: View {
    @Environment(\.reportScale) private var scale
    let dominance: [Side: Double]
    @State private var shown: Side?
    @State private var explaining = false

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        ReportCard(padding: 28, radius: 32, stretches: true) {
            VStack(alignment: .leading, spacing: 20 * scale) {
                HStack(spacing: 20 * scale) {
                    Image(systemName: "hand.raised")
                        .reportFont(size: 40 * scale, weight: .regular)
                        .foregroundStyle(ReportColors.ink)
                        .accessibilityHidden(true)
                    Text("Aktivitas Tangan")
                        .reportFont(size: 34 * scale, weight: .bold)
                        .accessibilityAddTraits(.isHeader)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").reportFont(size: 25 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.ink)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu aktivitas tangan")
                    .popover(isPresented: $explaining) {
                        Text("Tangan yang lebih sering dipakai")
                            .reportFont(size: 22 * scale)
                            .padding(20 * scale)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 420 * scale)
                    }
                }
                .foregroundStyle(ReportColors.ink)
                if dominance.isEmpty {
                    Text("Belum ada data")
                        .reportFont(size: 32 * scale, weight: .medium)
                        .foregroundStyle(ReportColors.gray)
                        .frame(maxWidth: .infinity, minHeight: 300 * scale)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 40 * scale) { ring; legends }
                        VStack(spacing: 28 * scale) { ring; legends }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Kiri \(percent.left)%, kanan \(percent.right)%"))
                }
            }
        }
    }

    private var legends: some View {
        VStack(alignment: .leading, spacing: 26 * scale) {
            legend("Kiri", percent.left, dot: ReportColors.blue, text: ReportColors.blueText)
            legend("Kanan", percent.right, dot: ReportColors.orange, text: ReportColors.orangeText)
        }
    }

    private var ring: some View {
        let width = 40 * scale
        let size = 380 * scale
        let left = dominance[.left] ?? 0, right = dominance[.right] ?? 0
        let total = max(left + right, 0.0001)
        return ZStack {
            Circle().stroke(ReportColors.orange, lineWidth: width)
                .opacity(shown == .left ? 0.45 : 1)
            Circle().trim(from: 0, to: left / total)
                .stroke(ReportColors.blue, lineWidth: width)
                .rotationEffect(.degrees(-90))
                .opacity(shown == .right ? 0.45 : 1)
            if let shown {
                DominanceTip(side: shown, percent: shown == .left ? percent.left : percent.right)
                    .fixedSize()
            }
        }
        .padding(width / 2)
        .frame(width: size, height: size)
        .contentShape(Circle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let point): shown = side(at: point, size: size, ringWidth: width, leftShare: left / total)
            case .ended: shown = nil
            }
        }
        .onTapGesture { point in
            let tapped = side(at: point, size: size, ringWidth: width, leftShare: left / total)
            shown = tapped == shown ? nil : tapped
        }
        .accessibilityHidden(true)
    }

    private func side(at point: CGPoint, size: CGFloat, ringWidth: CGFloat, leftShare: Double) -> Side? {
        let dx = point.x - size / 2, dy = point.y - size / 2
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance >= size / 2 - ringWidth - 8 * scale, distance <= size / 2 + 8 * scale else { return nil }
        var turn = atan2(dx, -dy) / (2 * .pi)
        if turn < 0 { turn += 1 }
        return turn < leftShare ? .left : .right
    }

    private func legend(_ title: LocalizedStringKey, _ value: Int, dot: Color, text: Color) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HStack(spacing: 16 * scale) {
                Circle().fill(dot).frame(width: 16 * scale, height: 16 * scale)
                Text(title).reportFont(size: 28 * scale, weight: .semibold).foregroundStyle(text)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8 * scale) {
                Text("\(value)").reportFont(size: 72 * scale, weight: .bold)
                Text("%").reportFont(size: 34 * scale, weight: .semibold)
            }
            .foregroundStyle(text)
        }
    }
}
