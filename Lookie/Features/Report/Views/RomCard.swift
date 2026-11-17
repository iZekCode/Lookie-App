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

    private var note: String? { RomInsight(degrees: degrees).map(ReportInsightText.rom) }

    var body: some View {
        ReportCard(padding: 16) {
            VStack(spacing: 0) {
                HStack(spacing: 8 * scale) {
                    ReportHeading(title: "ROM tertinggi")
                        .foregroundStyle(.black)
                    Button { explaining = true } label: {
                        Image(decorative: "reportInfo").resizable().scaledToFit().frame(width: 24 * scale, height: 24 * scale)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu ROM")
                    .popover(isPresented: $explaining) {
                        Text("Sudut tertinggi saat lengan diangkat ke samping.")
                            .font(ReportFont.make(22 * scale))
                            .padding(20 * scale)
                            .frame(width: 420 * scale)
                    }
                    Spacer()
                }
                Spacer(minLength: 0)
                Image(decorative: "reportRomFigure").resizable().scaledToFit().frame(width: 427 * scale, height: 184 * scale)
                Spacer(minLength: 0)
                HStack(spacing: 32 * scale) {
                    tile(.left)
                    tile(.right)
                }
                Spacer(minLength: 0)
                if let note { ReportInsightNote(text: note) }
                Spacer(minLength: 0)
                Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                    .font(ReportFont.make(16 * scale))
                    .foregroundStyle(ReportPalette.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(minHeight: 664 * scale)
    }

    // A green tile: the side, the number, and the little dial behind them; it grows taller with Larger Text instead of letting the words run over each other.
    private func tile(_ side: Side) -> some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            Text(side == .left ? "Kiri" : "Kanan")
                .font(ReportFont.make(34 * scale))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .font(ReportFont.make(72 * scale))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .padding(.leading, 24 * scale).padding(.top, 27 * scale).padding(.bottom, 12 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 217 * scale)
        .background {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                    .fill(LinearGradient(colors: [ReportPalette.tileTop, ReportPalette.tileBottom], startPoint: .top, endPoint: .bottom))
                Image(decorative: "reportGauge").resizable().scaledToFit().frame(width: 106 * scale, height: 98 * scale)
                    .padding(.trailing, 24 * scale).padding(.bottom, 24 * scale)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(side == .left ? "Kiri" : "Kanan")
        .accessibilityValue(degrees[side].map { "\(Int($0.rounded())) derajat" } ?? "Belum ada data")
    }
}
