//
//  BackCircleButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A white round button with an arrow, a left one to go back by default; a right one can go forward.
struct BackCircleButton: View {
    var size: CGFloat = 100
    var symbol = "chevron.left"
    var label: LocalizedStringKey = "Kembali"
    let action: () -> Void
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(size: size * 0.4, weight: .semibold)
                .foregroundStyle(.black)
                .frame(width: size * Theme.grown(growth), height: size * Theme.grown(growth))
                .background(.white, in: Circle())
                .overlay(Circle().stroke(.black, lineWidth: 1))
                .shadow(color: .black.opacity(0.25), radius: 2, x: 5, y: 5)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}

#Preview {
    BackCircleButton {}
        .padding()
        .background(.brown)
}
