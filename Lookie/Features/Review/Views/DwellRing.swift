//
//  DwellRing.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// Puts the filling ring on a button an open hand rests on, and zooms the button in a little as it fills, the same zoom a press gives.
struct DwellRing: ViewModifier {
    let progress: Double
    var alignment: Alignment = .trailing

    func body(content: Content) -> some View {
        content
            .overlay(alignment: alignment) {
                if progress > 0 { HoldRing(progress: progress, tint: .black).padding(.horizontal, 22).accessibilityHidden(true) }
            }
            .scaleEffect(1 + 0.08 * progress)
    }
}

extension View {
    func dwellRing(progress: Double, alignment: Alignment = .trailing) -> some View {
        modifier(DwellRing(progress: progress, alignment: alignment))
    }
}

#Preview {
    GlassButton(title: "Simpan", width: 240) {}
        .dwellRing(progress: 0.5)
        .padding()
        .background(.gray)
}
