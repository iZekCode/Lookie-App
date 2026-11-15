//
//  PDFBox.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// The square-cornered box every block of a PDF report sits in: a thin border on white, with an optional title.
struct PDFBox<Content: View>: View {
    var title: LocalizedStringKey?
    var stretches = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                ReportHeading(title: title, size: 15)
                    .foregroundStyle(.black)
            }
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        .background(shape.fill(Color.white))
        .overlay(shape.stroke(ReportPalette.border, lineWidth: 1))
    }
}
