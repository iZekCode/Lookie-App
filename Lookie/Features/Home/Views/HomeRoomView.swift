//
//  HomeRoomView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import SwiftUI

// The 3D room that fills the home page; its look follows the clock unless a time is forced, and a plain wall colour shows only if the room is not loaded yet.
struct HomeRoomView: View {
    let loader: HomeRoomLoader
    var forcedTime: TimeOfDay?

    @State private var room: HomeRoom?

    init(loader: HomeRoomLoader, forcedTime: TimeOfDay? = nil) {
        self.loader = loader
        self.forcedTime = forcedTime
        _room = State(initialValue: loader.room)
    }

    var body: some View {
        ZStack {
            Color(red: 0.93, green: 0.89, blue: 0.82)
            if let room {
                HomeRoomSceneView(room: room)
            }
        }
        .task(id: forcedTime) {
            if room == nil { room = await loader.ready() }
            guard let room else { return }
            var animated = false
            while !Task.isCancelled {
                await room.show(forcedTime ?? TimeOfDay(date: .now), animated: animated)
                animated = true
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }
}

private struct HomeRoomSceneView: UIViewRepresentable {
    let room: HomeRoom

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
