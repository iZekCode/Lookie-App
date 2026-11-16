//
//  GlassIconButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A round liquid glass button with one black symbol, for going back, closing and the like.
struct GlassIconButton: View {
    let symbol: String
    let label: LocalizedStringKey
    var size: CGFloat = Theme.minTap
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        let side = size * Theme.grown(growth)
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(size: size * 0.48, weight: .semibold)
                .foregroundStyle(.black)
                .frame(width: side, height: side)
                .glassSurface(in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}

#Preview {
    GlassIconButton(symbol: "chevron.backward", label: "Kembali") {}
        .padding(60)
        .background(.cyan)
}
