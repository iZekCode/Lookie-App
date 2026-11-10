//
//  ReportCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The white rounded panel the report's blocks sit on.
struct ReportCard<Content: View>: View {
    @Environment(\.reportScale) private var scale
    var padding: CGFloat = 24
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
        content
            .padding(padding * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: shape)
            .overlay(shape.stroke(ReportPalette.border, lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 3 * scale, y: 3 * scale)
    }
}
