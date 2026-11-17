//
//  ReportInsightNote.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// A short "Catatan" under a report card that tells a parent what the numbers mean.
struct ReportInsightNote: View {
    @Environment(\.reportScale) private var scale
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8 * scale) {
            HStack(spacing: 10 * scale) {
                Image(systemName: "lightbulb")
                    .scaledFont(size: 28 * scale, weight: .medium)
                    .accessibilityHidden(true)
                Text("Catatan")
                    .scaledFont(size: 32 * scale, weight: .semibold)
            }
            .foregroundStyle(ReportColors.orangeText)
            Text(text)
                .scaledFont(size: 28 * scale, weight: .regular)
                .foregroundStyle(ReportColors.orangeText)
                .lineSpacing(4 * scale)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ReportColors.orangeSoft, in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16 * scale, style: .continuous).stroke(ReportColors.orangeEdge, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
