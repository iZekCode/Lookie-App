//
//  GalleryRoundButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A round icon button big enough for small hands.
struct GalleryRoundButton: View {
    let symbol: String
    let tint: Color
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(size: 34, weight: .bold)
                .foregroundStyle(.white)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .background(tint.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 4))
                .shadow(color: tint.opacity(0.4), radius: 10, y: 5)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}
