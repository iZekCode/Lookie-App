//
//  ReportHeading.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A bold title: the hand-written font has one weight only, so the text is drawn twice with a tiny shift to look thicker.
struct ReportHeading: View {
    @Environment(\.reportScale) private var scale
    let title: LocalizedStringKey
    var size: CGFloat = 34

    var body: some View {
        ZStack(alignment: .leading) {
            Text(title)
            Text(title).offset(x: 0.9 * scale)
                .accessibilityHidden(true)
            Text(title).offset(y: 0.9 * scale)
                .accessibilityHidden(true)
        }
        .font(ReportFont.make(size * scale))
    }
}
