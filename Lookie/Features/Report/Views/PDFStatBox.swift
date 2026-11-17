//
//  PDFStatBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One number in a PDF report on a soft blue box, like the screen's number cards: a title with its icon and a big value.
struct PDFStatBox: View {
    let icon: String?
    let title: LocalizedStringKey
    let value: [StatCard.Part]

    var body: some View {
        PDFBox(tint: .blue, stretches: true) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: StatCard.symbol(for: icon))
                        .font(.system(size: 12))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(ReportColors.ink)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                ForEach(value) { part in
                    Text(part.text)
                        .font(.system(size: part.isUnit ? 11 : 26, weight: part.isUnit ? .regular : .medium))
                }
            }
            .foregroundStyle(ReportColors.blueText)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }
}
