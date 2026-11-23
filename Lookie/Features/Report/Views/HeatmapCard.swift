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
        ReportCard(padding: 36) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 16 * scale) {
                    Text("Heatmap")
                        .reportFont(size: 34 * scale, weight: .bold)
                        .accessibilityAddTraits(.isHeader)
                        .foregroundStyle(ReportColors.ink)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").reportFont(size: 25 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blueText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu heatmap")
                    .popover(isPresented: $explaining) {
                        Text("Bagian kanvas yang paling sering dilukis")
                            .reportFont(size: 22 * scale)
                            .padding(20 * scale)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 420 * scale)
                    }
                }
                if let note { ReportInsightNote(title: "Area gerak anak", text: note) }
                picture
                HStack(spacing: 36 * scale) {
                    legend("Kiri", isOn: $showLeft, color: ReportColors.blue, text: ReportColors.blueText, other: showRight)
                    legend("Kanan", isOn: $showRight, color: ReportColors.orange, text: ReportColors.orangeText, other: showLeft)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // A tick box for one hand; the last one left ticked cannot be switched off, so the picture never goes blank by accident.
    private func legend(_ title: LocalizedStringKey, isOn: Binding<Bool>, color: Color, text: Color, other: Bool) -> some View {
        Button {
            guard !isOn.wrappedValue || other else { return }
            withAnimation(.easeInOut(duration: 0.2)) { isOn.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 10 * scale) {
                Image(systemName: isOn.wrappedValue ? "checkmark.square.fill" : "square")
                    .reportFont(size: 30 * scale, weight: .regular)
                    .foregroundStyle(color)
                Text(title)
                    .reportFont(size: 28 * scale, weight: .semibold)
                    .foregroundStyle(text)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(isOn.wrappedValue ? .isSelected : [])
    }

    private var picture: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 25 * scale, style: .continuous).fill(ReportColors.picture)
            RoundedRectangle(cornerRadius: 25 * scale, style: .continuous).stroke(ReportColors.pictureEdge, lineWidth: 1.5)
            if let cells, let image = HeatmapImage.make(cells: cells, tint: side) {
                Color.white
                    .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
                    .overlay {
                        Image(decorative: image, scale: 1).resizable().interpolation(.high).blur(radius: 8)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
                    .padding(12 * scale)
                    .accessibilityLabel("Peta panas gerakan tangan di kanvas")
            } else {
                Text("Belum ada data")
                    .reportFont(size: 24 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.gray)
            }
        }
        .frame(maxWidth: 1028 * scale, minHeight: 420 * scale)
        .frame(maxWidth: .infinity)
    }
}
