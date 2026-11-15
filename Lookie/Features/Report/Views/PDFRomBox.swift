//
//  PDFRomBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The highest the child lifted each arm to the side, in degrees, on two green tiles like the screen's.
struct PDFRomBox: View {
    let degrees: [Side: Double]
    // Tiles one above the other, for a tall narrow box.
    var stacked = false

    var body: some View {
        PDFBox(title: "ROM tertinggi", stretches: true) {
            if stacked {
                VStack(spacing: 8) {
                    tile(.left)
                    tile(.right)
                }
            } else {
                HStack(spacing: 8) {
                    tile(.left)
                    tile(.right)
                }
            }
        }
    }

    private func tile(_ side: Side) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(side == .left ? "Kiri" : "Kanan")
                .font(ReportFont.make(13))
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .font(ReportFont.make(24))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: stacked ? .infinity : nil, alignment: .leading)
        .background(LinearGradient(colors: [ReportPalette.tileTop, ReportPalette.tileBottom], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
