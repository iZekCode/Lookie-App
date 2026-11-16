//
//  View+GlassSurface.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

extension View {
    // Puts a milky white liquid glass pane behind a view that reacts to touch; older iPads get a frosted look instead. `milk` is how white it is, and a pane that only holds other things turns off the touch reaction.
    @ViewBuilder
    func glassSurface<S: Shape>(in shape: S, milk: Double = 0.5, reacts: Bool = true) -> some View {
        if #available(iOS 26, *) {
            glassEffect(reacts ? .regular.tint(Theme.glassTint.opacity(milk)).interactive() : .regular.tint(Theme.glassTint.opacity(milk)), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
                .background(Theme.glassTint.opacity(milk * 0.8), in: shape)
                .overlay(shape.stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }
}
