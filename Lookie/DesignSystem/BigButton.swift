//
//  BigButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

// A big rounded button with a colour fade, a white edge and a soft shadow.
struct BigButton: View {
    let title: LocalizedStringKey
    let symbol: String
    let tint: Color
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous)
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .scaledFont(size: 30, weight: .bold)
                    .accessibilityHidden(true)
                Text(title)
                    .scaledFont(size: 30, weight: .heavy, design: .rounded)
            }
            .foregroundStyle(.white)
            .frame(minWidth: 320 * Theme.grown(growth), minHeight: Theme.minTap * Theme.grown(growth))
            .padding(.horizontal, 28)
            .background(tint.gradient, in: shape)
            .overlay(shape.stroke(.white, lineWidth: 4))
            .shadow(color: tint.opacity(0.4), radius: 12, y: 6)
            .contentShape(shape)
        }
        .buttonStyle(.tapSound)
    }
}

#Preview {
    BigButton(title: "Mulai menggambar", symbol: "paintbrush.pointed.fill", tint: Theme.paint) {}
}
