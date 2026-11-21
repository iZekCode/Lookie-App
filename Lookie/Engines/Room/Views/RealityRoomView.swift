//
//  RealityRoomView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import SwiftUI

// Marks where a page wants its baked room: the room itself is drawn by the app's one `RoomDisplayView` under the page, so this view is see-through and only asks for the room while the page is on screen.
struct RealityRoomView: View {
    let room: any RealityRoom
    var display = RoomDisplay.shared

    @State private var token = UUID()

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { display.show(room, token: token) }
            .onDisappear { display.hide(token: token) }
    }
}
