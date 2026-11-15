//
//  HomeRoomLoader.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation

// Loads the home room once when the app starts and keeps it, so Home never waits for the room and coming back from another page is instant.
@MainActor
final class HomeRoomLoader {
    private(set) var room: HomeRoom?
    private var loading: Task<HomeRoom?, Never>?

    init() {
        loading = Task { [weak self] in
            let room = await HomeRoom.load()
            await room?.show(TimeOfDay(date: .now), animated: false)
            self?.room = room
            return room
        }
    }

    // The room, waiting for it if it is still loading; nil if it could not load.
    func ready() async -> HomeRoom? {
        if let room { return room }
        return await loading?.value
    }
}
