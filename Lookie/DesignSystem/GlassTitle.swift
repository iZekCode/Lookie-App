//
//  GlassTitle.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A page title on a liquid glass capsule in black hand-written letters, so it reads on any wall; `scale` turns Figma points into screen points.
struct GlassTitle: View {
    let title: LocalizedStringKey
    var scale: CGFloat = 1
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        let fontScale = scale
        let grown = scale * Theme.grown(growth)
        Text(title)
            .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * fontScale)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 64 * grown)
            .padding(.vertical, 18 * grown)
            .glassSurface(in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    GlassTitle(title: "Pilih Mode")
        .padding(60)
        .background(.cyan)
}
