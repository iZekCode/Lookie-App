//
//  RealityRoomView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import SwiftUI

// Draws a baked room full screen through the room's own camera; touches pass through to the page on top. The newest view takes the room and gives it back when it goes.
struct RealityRoomView: View {
    let room: any RealityRoom

    @State private var holder = Entity()

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            room.views.claim(holder)
            content.add(holder)
        }
        .background(Color.black)
        .allowsHitTesting(false)
        .onAppear { room.views.claim(holder) }
        .onDisappear { room.views.release(holder) }
    }
}
