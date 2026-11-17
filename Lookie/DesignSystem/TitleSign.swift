//
//  TitleSign.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A cream wooden sign hanging from two ropes at the top of a page, with the title written on it in bold.
struct TitleSign: View {
    let title: LocalizedStringKey
    var scale: CGFloat = 1

    static let size = CGSize(width: 500, height: 133.2)
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        let fontScale = scale
        let scale = fontScale * Theme.grown(growth)
        return ZStack(alignment: .topLeading) {
            Image(decorative: "signRopeLeft").resizable().frame(width: 33 * scale, height: 58 * scale).offset(x: 34.4 * scale)
            Image(decorative: "signRopeRight").resizable().frame(width: 33 * scale, height: 59 * scale).offset(x: 424.9 * scale)
            Image(decorative: "signBody").resizable().frame(width: 500 * scale, height: 101.6 * scale)
                .shadow(color: .black.opacity(0.25), radius: 2 * scale, x: 5 * scale, y: 5 * scale)
                .offset(y: 31.6 * scale)
            Text(title)
                .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                .foregroundStyle(Theme.signInk)
                .boldened(Theme.signInk, by: 1.6 * scale)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 440 * scale, height: 101.6 * scale)
                .offset(x: 30 * scale, y: 31.6 * scale)
        }
        .frame(width: Self.size.width * scale, height: Self.size.height * scale, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    TitleSign(title: "Pilih Mode")
        .padding()
        .background(.brown)
}
