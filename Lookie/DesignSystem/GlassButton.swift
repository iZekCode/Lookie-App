//
//  GlassButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

// A button made of liquid glass with the title in the hand-written font, the same size as a wooden sign.
struct GlassButton: View {
    let title: LocalizedStringKey
    let width: CGFloat
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let signRatio: CGFloat = 146.232 / 370.877

    var body: some View {
        let fontScale = width / 370.877
        let width = width * Theme.grown(growth)
        let height = width * Self.signRatio
        Button(action: action) {
            Text(title)
                .font(Theme.signFont(size: 60 * fontScale))
                .foregroundStyle(.black)
                .boldened(.black, by: 1.2 * fontScale)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 40 * fontScale)
                .frame(width: width, height: height)
                .glassSurface(in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.tapSound)
    }
}

#Preview {
    GlassButton(title: "Galeri", width: 371) {}
        .padding(60)
        .background(.cyan)
}
