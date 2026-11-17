//
//  PDFRomBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The highest the child lifted each arm to the side, in degrees, on a soft blue tile for the left arm and a soft orange one for the right, like the screen's.
struct PDFRomBox: View {
    let degrees: [Side: Double]

    var body: some View {
        PDFBox(title: "ROM tertinggi", stretches: true) {
            HStack(spacing: 8) {
                tile(.left)
                tile(.right)
            }
        }
    }

    private func tile(_ side: Side) -> some View {
        let isLeft = side == .left
        return VStack(alignment: .leading, spacing: 2) {
            Text(isLeft ? "Kiri" : "Kanan")
                .font(.system(size: 11))
            Text(degrees[side].map { "\(Int($0.rounded()))°" } ?? "—")
                .font(.system(size: 24, weight: .medium))
        }
        .foregroundStyle(isLeft ? ReportColors.blueText : ReportColors.orangeText)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isLeft ? ReportColors.blueSoft : ReportColors.orangeSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
