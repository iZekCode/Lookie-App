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

    private var percent: DominancePercent { DominancePercent(dominance: dominance) }

    var body: some View {
        ReportCard(padding: 28, stretches: true) {
            VStack(alignment: .leading, spacing: 20 * scale) {
                HStack(spacing: 12 * scale) {
                    Image(systemName: "hand.raised")
                        .scaledFont(size: 34 * scale, weight: .regular)
                        .accessibilityHidden(true)
                    Text("Tangan dominan")
                        .scaledFont(size: 34 * scale, weight: .semibold)
                        .accessibilityAddTraits(.isHeader)
                }
                .foregroundStyle(ReportColors.ink)
                if dominance.isEmpty {
                    Text("Belum ada data")
                        .scaledFont(size: 32 * scale, weight: .medium)
                        .foregroundStyle(ReportColors.gray)
                        .frame(maxWidth: .infinity, minHeight: 300 * scale)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 40 * scale) { ring; legends }
                        VStack(spacing: 28 * scale) { ring; legends }
                    }
                    .frame(maxWidth: .infinity)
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

    // The pointer or a tap on a part of the ring shows that hand's name and share in the middle.
    private var ring: some View {
        let width = 56 * scale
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

    // Which part of the ring a point is on, counted clockwise from the top; nil in the hole and outside the ring.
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
            HStack(spacing: 10 * scale) {
                Circle().fill(dot).frame(width: 18 * scale, height: 18 * scale)
                Text(title).scaledFont(size: 30 * scale, weight: .regular).foregroundStyle(ReportColors.ink)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4 * scale) {
                Text("\(value)").scaledFont(size: 64 * scale, weight: .medium)
                Text("%").scaledFont(size: 34 * scale, weight: .medium)
            }
            .foregroundStyle(text)
        }
    }
}
