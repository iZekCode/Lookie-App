//
//  ReportCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The rounded panel the report's blocks sit on: white, or soft blue for the small number cards.
struct ReportCard<Content: View>: View {
    @Environment(\.reportScale) private var scale
    var padding: CGFloat = 24
    var radius: CGFloat = 24
    var stretches = false
    var tinted = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius * scale, style: .continuous)
        content
            .padding(padding * scale)
            .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
            .background { shape.fill(tinted ? ReportColors.blueSoft : .white).shadow(color: ReportColors.shadow.opacity(0.05), radius: 12 * scale, y: 8 * scale) }
            .overlay(shape.stroke(tinted ? ReportColors.blueEdge : ReportColors.line, lineWidth: 1.5))
    }
}
