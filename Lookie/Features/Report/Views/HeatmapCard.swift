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
    @State private var side: Side?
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

    var body: some View {
        ReportCard(padding: 16) {
            VStack(spacing: 30 * scale) {
                ViewThatFits(in: .horizontal) {
                    heading(picker: true)
                    VStack(alignment: .leading, spacing: 16 * scale) {
                        heading(picker: false)
                        picker
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                picture
                if let note { ReportInsightNote(text: note) }
            }
        }
        .frame(minHeight: 664 * scale)
    }

    private func heading(picker showsPicker: Bool) -> some View {
        HStack(spacing: 8 * scale) {
            ReportHeading(title: "Heatmap")
                .foregroundStyle(.black)
            Button { explaining = true } label: {
                Image(decorative: "reportInfo").resizable().scaledToFit().frame(width: 24 * scale, height: 24 * scale)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Apa itu heatmap")
            .popover(isPresented: $explaining) {
                Text("Bagian kanvas yang paling sering dilukis")
                    .font(ReportFont.make(22 * scale))
                    .padding(20 * scale)
                    .frame(width: 420 * scale)
            }
            Spacer()
            if showsPicker { picker }
        }
    }

    private var picker: some View {
        HStack(spacing: 4 * scale) {
            option("Semua", nil)
            option("Kiri", .left)
            option("Kanan", .right)
        }
        .padding(4 * scale)
        .frame(minWidth: 340 * scale)
        .background(.white, in: Capsule())
        .overlay(Capsule().stroke(ReportPalette.green, lineWidth: 1))
    }

    private func option(_ title: LocalizedStringKey, _ choice: Side?) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { side = choice }
        } label: {
            Text(title)
                .font(ReportFont.make(22 * scale))
                .foregroundStyle(side == choice ? .white : .black)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 8 * scale)
                .frame(maxWidth: .infinity, minHeight: 44 * scale)
                .background(side == choice ? ReportPalette.green : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(side == choice ? .isSelected : [])
    }

    private var picture: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).fill(ReportPalette.border)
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
                    .font(ReportFont.make(22 * scale))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 360 * scale, maxHeight: .infinity)
    }
}
