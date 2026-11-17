//
//  HeatmapCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// Where the hands painted on the canvas, for both hands, the left hand or the right hand.
struct HeatmapCard: View {
    @Environment(\.reportScale) private var scale
    let session: PaintingSession?
    @State private var showLeft = true
    @State private var showRight = true
    @State private var explaining = false

    private var cells: [Double]? { session?.heatmap(side: side) }

    // The same for every button: it sums up the whole painting, and the buttons only change the picture.
    private var note: String? {
        guard let session else { return nil }
        let cells = Side.allCases.reduce(into: [Side: [Double]]()) { $0[$1] = session.heatmap(side: $1) }
        guard let insight = HeatmapInsight(cells: cells, dominance: session.dominance) else {
            return (session.heatmap(side: nil) ?? []).reduce(0, +) > 0 ? ReportInsightText.heatmapTooShort : nil
        }
        return ReportInsightText.heatmap(insight)
    }

    private var side: Side? {
        switch (showLeft, showRight) {
        case (true, false): .left
        case (false, true): .right
        default: nil
        }
    }

    var body: some View {
        ReportCard(padding: 24, stretches: true) {
            VStack(alignment: .leading, spacing: 20 * scale) {
                HStack(spacing: 10 * scale) {
                    Text("Heatmap")
                        .scaledFont(size: 32 * scale, weight: .semibold)
                        .accessibilityAddTraits(.isHeader)
                        .foregroundStyle(ReportColors.ink)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").scaledFont(size: 24 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.gray)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu heatmap")
                    .popover(isPresented: $explaining) {
                        Text("Bagian kanvas yang paling sering dilukis")
                            .scaledFont(size: 22 * scale)
                            .padding(20 * scale)
                            .frame(width: 420 * scale)
                    }
                }
                if let note { ReportInsightNote(text: note) }
                picture
                HStack(spacing: 28 * scale) {
                    Spacer()
                    legend("Kiri", isOn: $showLeft, color: ReportColors.blue, other: showRight)
                    legend("Kanan", isOn: $showRight, color: ReportColors.orange, other: showLeft)
                }
            }
        }
    }

    // A tick box for one hand; the last one left ticked cannot be switched off, so the picture never goes blank by accident.
    private func legend(_ title: LocalizedStringKey, isOn: Binding<Bool>, color: Color, other: Bool) -> some View {
        Button {
            guard !isOn.wrappedValue || other else { return }
            withAnimation(.easeInOut(duration: 0.2)) { isOn.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 10 * scale) {
                Image(systemName: isOn.wrappedValue ? "checkmark.square.fill" : "square")
                    .scaledFont(size: 30 * scale, weight: .regular)
                    .foregroundStyle(color)
                Text(title)
                    .scaledFont(size: 28 * scale, weight: .medium)
                    .foregroundStyle(ReportColors.ink)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(isOn.wrappedValue ? .isSelected : [])
    }

    private var picture: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(ReportColors.picture)
            if let cells, let image = HeatmapImage.make(cells: cells, tint: side) {
                Color.white
                    .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
                    .overlay {
                        Image(decorative: image, scale: 1).resizable().interpolation(.high).blur(radius: 8)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10 * scale, style: .continuous))
                    .padding(12 * scale)
                    .accessibilityLabel("Peta panas gerakan tangan di kanvas")
            } else {
                Text("Belum ada data")
                    .scaledFont(size: 24 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.gray)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 420 * scale, maxHeight: .infinity)
    }
}
