//
//  HeatmapCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Where the hands painted on the canvas: both hands or one, for the whole day or for one painting.
struct HeatmapCard: View {
    let sessions: [PaintingSession]
    @State private var side: Side?
    @State private var painting: Painting.ID?

    private var cells: [Double]? { DayReport.heatmap(of: sessions, painting: painting, side: side) }

    var body: some View {
        ReportCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Peta panas")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("Di bagian kanvas mana tangan melukis")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    chip("Kedua tangan", selected: side == nil, tint: .orange) { side = nil }
                    chip("Kiri", selected: side == .left, tint: Side.left.reportTint) { side = .left }
                    chip("Kanan", selected: side == .right, tint: Side.right.reportTint) { side = .right }
                }
                paintingChips
                if let cells, let image = HeatmapImage.make(cells: cells, tint: side) {
                    HeatmapPicture(image: image)
                } else if cells == nil {
                    Text("Data per tangan belum ada untuk lukisan ini.")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                } else {
                    Text("Belum ada waktu melukis yang tercatat.")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder private var paintingChips: some View {
        let chips = HeatmapChip.chips(for: sessions)
        if !chips.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    chip("Semua gambar", selected: painting == nil, tint: .indigo) { painting = nil }
                    ForEach(chips) { item in
                        chip("Gambar \(item.number) · \(item.paintedAt.formatted(.dateTime.hour().minute()))",
                             selected: painting == item.id, tint: .indigo) { painting = item.id }
                    }
                }
            }
        }
    }

    private func chip(_ title: LocalizedStringKey, selected: Bool, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { action() }
        } label: {
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .foregroundStyle(selected ? .white : tint)
                .background(selected ? tint : tint.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.tapSound)
    }
}

// The glow over a blank canvas, softened so single cells blend together.
private struct HeatmapPicture: View {
    let image: CGImage

    var body: some View {
        Color.white
            .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
            .frame(maxWidth: .infinity)
            .overlay {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .blur(radius: 8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(6)
            .background(Color(red: 0.55, green: 0.4, blue: 0.3), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityLabel("Peta panas gerakan tangan di kanvas")
    }
}
