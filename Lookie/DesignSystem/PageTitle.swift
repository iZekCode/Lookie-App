//
//  PageTitle.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A page title straight on the wall in plain black hand-written letters, with no box, so it cannot be mistaken for a button; `scale` turns Figma points into screen points.
struct PageTitle: View {
    let title: LocalizedStringKey
    var scale: CGFloat = 1
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        Text(title)
            .font(Theme.signFont(size: Theme.FontSize.title * scale * Theme.grown(growth)))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * scale)
            .lineLimit(1)
            .minimumScaleFactor(0.3)
            .padding(9 * scale)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    PageTitle(title: "Pilih Mode")
        .padding(60)
        .background(.gray)
}
