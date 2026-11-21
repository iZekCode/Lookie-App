//
//  GalleryRoomSceneView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import RealityKit
import SwiftUI

// Draws the gallery rooms full screen; touches pass through to the page on top. The rooms can only show in one view at a time, so the newest view takes them and gives them back when it goes.
struct GalleryRoomSceneView: View {
    let room: GalleryRoom

    @State private var holder = Entity()

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            room.claim(holder)
            content.add(holder)
        }
        .background(Color.black)
        .allowsHitTesting(false)
        .onAppear { room.claim(holder) }
        .onDisappear { room.release(holder) }
    }
}
