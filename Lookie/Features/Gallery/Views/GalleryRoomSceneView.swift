//
//  GalleryRoomSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import SwiftUI

// Draws the gallery rooms full screen; touches pass through to the page on top.
struct GalleryRoomSceneView: UIViewRepresentable {
    let room: GalleryRoom

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero, options: nil)
        view.scene = room.scene
        view.pointOfView = room.cameraNode
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.isPlaying = true
        view.allowsCameraControl = false
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {}
}
