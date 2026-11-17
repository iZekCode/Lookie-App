//
//  DwellButton.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A big button that a finger can tap, or an open hand can rest on while a ring fills.
struct DwellButton: View {
    let title: LocalizedStringKey
    let symbol: String
    let tint: Color
    let progress: Double
    let action: () -> Void

    var body: some View {
        BigButton(title: title, symbol: symbol, tint: tint, action: action)
            .overlay(alignment: .trailing) {
                if progress > 0 { HoldRing(progress: progress).padding(.trailing, 22).accessibilityHidden(true) }
            }
            .scaleEffect(1 + 0.05 * progress)
    }
}

#Preview {
    DwellButton(title: "Simpan", symbol: "square.and.arrow.down.fill", tint: Theme.paint, progress: 0.5) {}
}
