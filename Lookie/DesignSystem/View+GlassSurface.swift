//
//  View+GlassSurface.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

extension View {
    // Puts a milky white liquid glass pane behind a view that reacts to touch; older iPads get a frosted look instead.
    @ViewBuilder
    func glassSurface<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.tint(Theme.glassTint.opacity(0.5)).interactive(), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
                .background(Theme.glassTint.opacity(0.4), in: shape)
                .overlay(shape.stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }
}
