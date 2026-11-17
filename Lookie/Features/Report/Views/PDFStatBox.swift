//
//  PDFStatBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One number in a PDF report: a title with its icon, a big value, and optional note and grey line.
struct PDFStatBox: View {
    let icon: String?
    let title: LocalizedStringKey
    let value: [StatCard.Part]
    var note: String?
    var caption: String?

    var body: some View {
        PDFBox(stretches: true) {
            HStack(spacing: 6) {
                if let icon {
                    Image(decorative: icon).resizable().scaledToFit().frame(width: 18, height: 18)
                }
                Text(title)
                    .font(ReportFont.make(14))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                ForEach(value) { part in
                    Text(part.text)
                        .font(ReportFont.make(part.isUnit ? 11 : 26))
                        .foregroundStyle(.black)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            if let note {
                Text(note)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(ReportPalette.green)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(ReportPalette.lime, in: Capsule())
            }
            if let caption {
                Text(caption)
                    .font(.system(size: 8.5))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
    }
}
