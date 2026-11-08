//
//  RoundButton.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A big round icon button for the corners of the canvas.
struct RoundButton: View {
    let symbol: String
    let tint: Color
    var faded = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white.opacity(faded ? 0.75 : 1))
                .frame(width: 72, height: 72)
                .background(tint.opacity(faded ? 0.45 : 1).gradient, in: Circle())
                .overlay(Circle().stroke(.white.opacity(faded ? 0.5 : 1), lineWidth: 3))
                .shadow(color: tint.opacity(faded ? 0.15 : 0.4), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
    }
}
