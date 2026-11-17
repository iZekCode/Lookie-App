//
//  RomCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The highest the child lifted each arm to the side, in degrees, with a small picture of the movement.
struct RomCard: View {
    @Environment(\.reportScale) private var scale
    let degrees: [Side: Double]
    @State private var explaining = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var note: String? { RomInsight(degrees: degrees).map(ReportInsightText.rom) }

    var body: some View {
        ReportCard(padding: 22, stretches: true) {
            VStack(alignment: .leading, spacing: 18 * scale) {
                HStack(spacing: 10 * scale) {
                    Text("ROM tertinggi")
                        .scaledFont(size: 32 * scale, weight: .semibold)
                        .accessibilityAddTraits(.isHeader)
                        .foregroundStyle(ReportColors.ink)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").scaledFont(size: 24 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.gray)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu ROM")
                    .popover(isPresented: $explaining) {
                        Text("Sudut tertinggi saat lengan diangkat ke samping.")
                            .scaledFont(size: 22 * scale)
                            .padding(20 * scale)
                            .frame(width: 420 * scale)
                    }
                }
                ReportInsightNote(text: note ?? ReportInsightText.romNotMeasured)
                let figure = Image(decorative: "reportRomFigure").resizable().scaledToFit()
                if typeSize >= .xxLarge {
                    VStack(spacing: 14 * scale) {
                        figure.frame(maxWidth: 430 * scale)
                        tile(.left)
                        tile(.right)
                    }
                } else {
                    HStack(spacing: 14 * scale) {
                        figure.frame(maxWidth: .infinity)
                        VStack(spacing: 12 * scale) {
                            tile(.left)
                            tile(.right)
                        }
                        .frame(width: 190 * scale)
                    }
                }
                Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                    .scaledFont(size: 16 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.gray)
            }
        }
    }

    // A soft tile: blue for the left arm, orange for the right, with the side and the angle.
    private func tile(_ side: Side) -> some View {
        let isLeft = side == .left
        return VStack(alignment: .leading, spacing: 2 * scale) {
            Text(isLeft ? "Kiri" : "Kanan")
                .scaledFont(size: 22 * scale, weight: .regular)
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .scaledFont(size: 54 * scale, weight: .medium)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .foregroundStyle(isLeft ? ReportColors.blueText : ReportColors.orangeText)
        .padding(14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isLeft ? ReportColors.blueSoft : ReportColors.orangeSoft, in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLeft ? "Kiri" : "Kanan")
        .accessibilityValue(degrees[side].map { "\(Int($0.rounded())) derajat" } ?? "Belum ada data")
    }
}
