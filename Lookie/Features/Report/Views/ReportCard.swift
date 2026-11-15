//
//  ReportCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The white rounded panel the report's blocks sit on.
struct ReportCard<Content: View>: View {
    @Environment(\.reportScale) private var scale
    var padding: CGFloat = 24
    var stretches = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        content
            .padding(padding * scale)
            .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
            .background { shape.fill(.white).shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 3 * scale, y: 4 * scale) }
            .overlay(shape.stroke(ReportPalette.border, lineWidth: 1))
    }
}
