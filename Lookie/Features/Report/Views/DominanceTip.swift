//
//  DominanceTip.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// The little box that tells which hand a bar or a ring part is, and its share, when a finger or the pointer is on it.
struct DominanceTip: View {
    @Environment(\.reportScale) private var scale
    let side: Side
    let percent: Int

    var body: some View {
        let isLeft = side == .left
        VStack(spacing: 2 * scale) {
            HStack(spacing: 8 * scale) {
                Circle().fill(isLeft ? ReportColors.blue : ReportColors.orange).frame(width: 14 * scale, height: 14 * scale)
                Text(isLeft ? "Tangan kiri" : "Tangan kanan")
                    .scaledFont(size: 22 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.ink)
            }
            Text("\(percent)%")
                .scaledFont(size: 34 * scale, weight: .semibold)
                .foregroundStyle(isLeft ? ReportColors.blueText : ReportColors.orangeText)
        }
        .padding(.horizontal, 16 * scale).padding(.vertical, 10 * scale)
        .background(.white, in: RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).stroke(ReportColors.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 4 * scale, y: 2 * scale)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
