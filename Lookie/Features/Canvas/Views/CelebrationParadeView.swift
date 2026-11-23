//
//  CelebrationParadeView.swift
//  Lookie
//
//  Created by Rizki Laeli on 23/11/26.
//

import RealityKit
import SwiftUI

// The see-through 3D layer that holds the flying characters above the message; touches go straight through it.
struct CelebrationParadeView: View {
    let parade: CelebrationParade

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            content.add(parade.root)
            parade.isOnScreen = true
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
