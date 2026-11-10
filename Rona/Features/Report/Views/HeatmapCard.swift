//
//  HeatmapCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// Where the hands painted on the canvas, for both hands (green), the left hand (blue) or the right hand (orange).
struct HeatmapCard: View {
    @Environment(\.reportScale) private var scale
    let session: PaintingSession?
    @State private var side: Side?

    private var cells: [Double]? { session?.heatmap(side: side) }

    var body: some View {
        ReportCard(padding: 16) {
            VStack(spacing: 30 * scale) {
                VStack(alignment: .leading, spacing: 12 * scale) {
                    Text("Heatmap")
                        .font(ReportFont.make(34 * scale, .bold))
                    Text("Letak tangan anak Anda melukis di atas kanvas")
                        .font(ReportFont.make(22 * scale, .medium))
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, alignment: .leading)
                picker
                picture
            }
        }
        .frame(height: 664 * scale)
    }

    private var picker: some View {
        HStack(spacing: 4 * scale) {
            option("Semua", nil, tint: ReportPalette.heatmapBoth)
            option("Kiri", .left, tint: ReportPalette.heatmapLeft)
            option("Kanan", .right, tint: ReportPalette.heatmapRight)
        }
        .padding(4 * scale)
        .frame(width: 561 * scale)
        .background(.white, in: Capsule())
        .overlay(Capsule().stroke(ReportPalette.green, lineWidth: 1))
    }

    private func option(_ title: LocalizedStringKey, _ choice: Side?, tint: Color) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { side = choice }
        } label: {
            Text(title)
                .font(ReportFont.make(22 * scale, .semibold))
                .foregroundStyle(side == choice ? .white : .black)
                .frame(maxWidth: .infinity, minHeight: 48 * scale)
                .background(side == choice ? tint : .clear, in: Capsule())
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
                    .font(ReportFont.make(22 * scale, .medium))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
