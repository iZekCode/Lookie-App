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
    var stretches = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint == .orange ? ReportColors.orangeText : ReportColors.ink)
            }
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        .background(shape.fill(fill))
        .overlay(shape.stroke(edge, lineWidth: 1))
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
