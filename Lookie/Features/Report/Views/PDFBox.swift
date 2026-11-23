//
//  PDFBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The rounded box every block of a PDF report sits in, like the cards on the screen: white with a thin border, or soft blue or orange, with an optional title.
struct PDFBox<Content: View>: View {
    enum Tint {
        case white, blue, orange
    }

    var title: LocalizedStringKey?
    var tint = Tint.white
    var radius: CGFloat = 20
    var padding: CGFloat = 22.5
    var spacing: CGFloat = 24
    var stretches = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: pdfPx(radius), style: .continuous)
        VStack(alignment: .leading, spacing: pdfPx(spacing)) {
            if let title {
                Text(title)
                    .font(ReportFonts.font(pdfPx(28), .bold))
                    .foregroundStyle(tint == .orange ? ReportColors.orangeText : ReportColors.ink)
            }
            content
        }
        .padding(pdfPx(padding))
        .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        .background(shape.fill(fill))
        .overlay(shape.stroke(edge, lineWidth: pdfPx(1.5)))
    }

    private var fill: Color {
        switch tint {
        case .white: .white
        case .blue: ReportColors.blueSoft
        case .orange: ReportColors.orangeSoft
        }
    }

    private var edge: Color {
        switch tint {
        case .white: ReportColors.line
        case .blue: ReportColors.blueEdge
        case .orange: ReportColors.orangeEdge
        }
    }
}
