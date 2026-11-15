//
//  GalleryRoomLoader.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation

// Loads the gallery rooms once when the app starts and keeps them, so the gallery opens without a black loading screen.
@MainActor
final class GalleryRoomLoader {
    private(set) var room: GalleryRoom?
    private var loading: Task<GalleryRoom?, Never>?

    init(clock: RoomClock) {
        loading = Task { [weak self] in
            let room = await GalleryRoom.load()
            await room?.show(clock.time, animated: false)
            self?.room = room
            return room
        }
    }

    // The rooms, waiting for them if they are still loading; nil if they could not load.
    func ready() async -> GalleryRoom? {
        if let room { return room }
        return await loading?.value
    }
}
