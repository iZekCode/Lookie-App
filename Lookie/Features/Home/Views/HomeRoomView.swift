//
//  HomeRoomView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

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
            if let room {
                RealityRoomView(room: room)
            } else {
                Color(red: 0.93, green: 0.89, blue: 0.82)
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
