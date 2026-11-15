//
//  HomeRoomView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import SwiftUI

// The 3D room that fills the home page; its look follows the clock unless a time is forced, and the treehouse picture shows while the room loads.
struct HomeRoomView: View {
    var forcedTime: TimeOfDay?

    @State private var room: HomeRoom?

    var body: some View {
        ZStack {
            Image("treehouseScenery")
                .resizable()
                .scaledToFill()
            if let room {
                HomeRoomSceneView(room: room)
            }
        }
        .task(id: forcedTime) {
            if room == nil { room = await HomeRoom.load() }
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
