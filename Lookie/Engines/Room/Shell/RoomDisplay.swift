//
//  RoomDisplay.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Foundation
import Observation

// Which baked room the app shows behind its pages. There is only one 3D view for the rooms, under every page: a page asks for its room when it appears and lets go when it leaves, and the newest ask wins. (Moving a room from one 3D view that is still on screen to a new one left the new view blank, so rooms never move between views.)
@MainActor
@Observable
final class RoomDisplay {
    static let shared = RoomDisplay()

    private(set) var room: (any RealityRoom)?
    @ObservationIgnored private var asks: [(token: UUID, room: any RealityRoom)] = []

    func show(_ room: any RealityRoom, token: UUID) {
        asks.removeAll { $0.token == token }
        asks.append((token, room))
        refresh()
    }

    func hide(token: UUID) {
        asks.removeAll { $0.token == token }
        refresh()
    }

    private func refresh() {
        let next = asks.last?.room
        if next !== room { room = next }
    }
}
