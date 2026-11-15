//
//  CanvasSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The 3D view that shows the easel; it tells the playground its size so the canvas always fills the window.
struct CanvasSceneView: UIViewRepresentable {
    let playground: Playground

    func makeUIView(context: Context) -> CanvasSCNView {
        let view = CanvasSCNView(frame: .zero, options: nil)
        view.scene = playground.scene
        view.pointOfView = playground.cameraNode
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.allowsCameraControl = false
        view.isOpaque = false
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.onLayout = { [playground] size in playground.layout(size: size) }
        return view
    }

    func updateUIView(_ view: CanvasSCNView, context: Context) {}
}

final class CanvasSCNView: SCNView {
    var onLayout: ((CGSize) -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?(bounds.size)
    }
}
