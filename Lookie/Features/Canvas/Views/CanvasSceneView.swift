//
//  CanvasSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import RealityKit
import SwiftUI

// The 3D view that shows the easel; it tells the playground its size so the canvas always fills the window. See-through where nothing is drawn, so the camera picture shows when the canvas is hidden.
struct CanvasSceneView: View {
    let playground: Playground

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            content.add(playground.root)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in playground.layout(size: size) }
    }
}
