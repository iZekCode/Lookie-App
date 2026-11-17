//
//  SignButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI
import CoreText

// A wooden sign you tap, with the title painted on it in the hand-written font.
struct SignButton: View {
    let title: LocalizedStringKey
    let width: CGFloat
    var bold = false
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let signRatio: CGFloat = 146.232 / 370.877
    private static let cropTop: CGFloat = 0.3041

    var body: some View {
        let fontScale = width / 370.877
        let width = width * Theme.grown(growth)
        let scale = width / 370.877
        let height = width * Self.signRatio
        Button(action: action) {
            Image(decorative: "primaryButton")
                .resizable()
                .aspectRatio(1, contentMode: .fit)
                .frame(width: width, height: width)
                .offset(y: -width * Self.cropTop)
                .frame(width: width, height: height, alignment: .top)
                .clipped()
                .overlay {
                    Text(title)
                        .font(Theme.signFont(size: 60 * fontScale))
                        .foregroundStyle(.white)
                        .boldened(bold ? .white : .clear, by: 1.6 * scale)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.4)
                        .padding(.horizontal, 40 * scale)
                        .offset(y: -4 * scale)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
    }
}

#Preview {
    SignButton(title: "Lihat Galeri", width: 371) {}
        .padding()
        .background(.cyan.opacity(0.3))
}
