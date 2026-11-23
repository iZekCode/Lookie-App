//
//  ReportInsightNote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A short note under a report title that tells a parent what the numbers mean; its heading is "Catatan" unless the card names it.
struct ReportInsightNote: View {
    @Environment(\.reportScale) private var scale
    var title: LocalizedStringKey = "Catatan"
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            HStack(spacing: 14 * scale) {
                Image(systemName: "lightbulb")
                    .scaledFont(size: 30 * scale, weight: .medium)
                    .accessibilityHidden(true)
                Text(title)
                    .scaledFont(size: 30 * scale, weight: .bold)
            }
            .foregroundStyle(ReportColors.orangeText)
            Text(text)
                .scaledFont(size: 26 * scale, weight: .regular)
                .foregroundStyle(ReportColors.orangeText)
                .lineSpacing(6 * scale)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 28 * scale)
        .padding(.vertical, 22 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ReportColors.orangeSoft, in: RoundedRectangle(cornerRadius: 20 * scale, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20 * scale, style: .continuous).stroke(ReportColors.orangeEdge, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }
}
