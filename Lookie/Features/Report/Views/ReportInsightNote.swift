//
//  ReportInsightNote.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// A short note under a report card that tells a parent what the numbers mean; on the green card it is drawn light on dark.
struct ReportInsightNote: View {
    @Environment(\.reportScale) private var scale
    let text: String
    var onDark = false

    var body: some View {
        HStack(alignment: .top, spacing: 12 * scale) {
            Image(systemName: "lightbulb.fill")
                .scaledFont(size: 24 * scale)
                .foregroundStyle(onDark ? ReportPalette.lime : ReportPalette.green)
                .accessibilityHidden(true)
            Text(text)
                .font(ReportFont.make(22 * scale))
                .foregroundStyle(onDark ? .white : .black)
                .lineSpacing(6 * scale)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16 * scale)
        .background(onDark ? Color.white.opacity(0.18) : ReportPalette.chosen, in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
