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
        ReportCard(padding: 36) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 16 * scale) {
                    Text("Range of Motion (ROM)")
                        .reportFont(size: 34 * scale, weight: .bold)
                        .accessibilityAddTraits(.isHeader)
                        .foregroundStyle(ReportColors.ink)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").reportFont(size: 25 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blueText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu ROM")
                    .popover(isPresented: $explaining) {
                        Text("Sudut tertinggi saat lengan diangkat ke samping")
                            .reportFont(size: 22 * scale)
                            .padding(20 * scale)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 420 * scale)
                    }
                }
                let figure = Image(decorative: "reportRomFigure").resizable().scaledToFit()
                let insight = ReportInsightNote(title: "Jangkauan gerak anak", text: note ?? ReportInsightText.romNotMeasured)
                if typeSize >= .xxLarge {
                    VStack(spacing: 24 * scale) {
                        figure.frame(maxWidth: 600 * scale)
                        insight
                        HStack(spacing: 18 * scale) { tile(.left); tile(.right) }
                    }
                } else {
                    HStack(spacing: 24 * scale) {
                        figure
                            .frame(maxWidth: 540 * scale)
                            .frame(maxWidth: .infinity)
                        VStack(spacing: 24 * scale) {
                            insight
                            HStack(spacing: 18 * scale) { tile(.left); tile(.right) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    // A soft tile: blue for the left arm, orange for the right, with the side and the angle.
    private func tile(_ side: Side) -> some View {
        let isLeft = side == .left
        return VStack(alignment: .leading, spacing: 6 * scale) {
            Text(isLeft ? "Kiri" : "Kanan")
                .reportFont(size: 28 * scale, weight: .semibold)
                .foregroundStyle(ReportColors.gray)
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .reportFont(size: 52 * scale, weight: .semibold)
                .foregroundStyle(isLeft ? ReportColors.blueText : ReportColors.orangeText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16 * scale)
        .padding(.top, 8 * scale)
        .padding(.bottom, 14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isLeft ? ReportColors.blueSoft : ReportColors.orangeTile, in: RoundedRectangle(cornerRadius: 20 * scale, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLeft ? "Kiri" : "Kanan")
        .accessibilityValue(degrees[side].map { "\(Int($0.rounded())) derajat" } ?? "Belum ada data")
    }
}
