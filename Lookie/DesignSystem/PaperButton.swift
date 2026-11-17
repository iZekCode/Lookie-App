//
//  PaperButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A cream paper sign you tap, with a short word on it; `scale` turns Figma points into screen points (the plain sign is drawn at the size the review page set, 0.89 of its first Figma size), and `wide` gives the longer sign.
struct PaperButton: View {
    let title: LocalizedStringKey
    var scale: CGFloat = 1
    var wide = false
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    static let size = CGSize(width: 250, height: 95.5)
    static let wideSize = CGSize(width: 442, height: 96)
    private static let plainShrink: CGFloat = 0.89

    var body: some View {
        Button(action: action) {
            if wide { wideSign } else { sign }
        }
        .buttonStyle(.tapSound)
    }

    private var sign: some View {
        let fontScale = scale * Self.plainShrink
        let scale = fontScale * Theme.grown(growth)
        return ZStack(alignment: .topLeading) {
            Image(decorative: "paperButton")
                .resizable()
                .frame(width: 259 * scale, height: 104.5 * scale)
                .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 5 * scale, y: 5 * scale)
            Text(title)
                .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                .foregroundStyle(Theme.signInk)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 210 * scale, height: Self.size.height * scale)
                .offset(x: 20 * scale)
        }
        .frame(width: Self.size.width * scale, height: Self.size.height * scale, alignment: .topLeading)
        .frame(minHeight: Theme.minTap)
        .contentShape(Rectangle())
    }

    private var wideSign: some View {
        let fontScale = scale
        let scale = fontScale * Theme.grown(growth)
        return ZStack(alignment: .topLeading) {
            Image(decorative: "paperButtonWide")
                .resizable()
                .frame(width: 451 * scale, height: 105 * scale)
                .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 5 * scale, y: 5 * scale)
            Text(title)
                .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                .foregroundStyle(Theme.signInk)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: Self.wideSize.width * scale, height: Self.wideSize.height * scale)
        }
        .frame(width: Self.wideSize.width * scale, height: Self.wideSize.height * scale, alignment: .topLeading)
        .frame(minHeight: Theme.minTap)
        .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 24) {
        PaperButton(title: "Simpan") {}
        PaperButton(title: "Pilih", wide: true) {}
    }
    .padding()
    .background(.gray)
}
