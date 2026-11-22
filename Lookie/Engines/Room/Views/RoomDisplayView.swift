//
//  RoomDisplayView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import SwiftUI

// The one 3D view for the baked rooms, full screen under every page: it shows whichever room the display holds, through that room's own camera, and black when there is none.
struct RoomDisplayView: View {
    let display: RoomDisplay

    // The holder the rooms hang from, and the room hanging there now.
    @MainActor
    private final class Stand {
        let holder = Entity()
        var shown: (any RealityRoom)?

        func swap(to room: (any RealityRoom)?) {
            guard room !== shown else { return }
            shown?.views.release(holder)
            room?.views.claim(holder)
            shown = room
        }
    }

    @State private var stand = Stand()

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.renderingEffects.antialiasing = .multisample4X
            content.add(stand.holder)
            stand.swap(to: display.room)
        } update: { _ in
            stand.swap(to: display.room)
        }
        .background(Color.black)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
