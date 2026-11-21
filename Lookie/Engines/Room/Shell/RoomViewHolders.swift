//
//  RoomViewHolders.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit

// A RealityKit room can show in only one view at a time. Each view that draws it hands over a holder; the room moves into the newest holder, and back to the one before when that view goes.
@MainActor
final class RoomViewHolders {
    let root: Entity
    private var holders: [Entity] = []

    init(root: Entity) {
        self.root = root
    }

    func claim(_ holder: Entity) {
        holders.removeAll { $0 === holder }
        holders.append(holder)
        holder.addChild(root)
    }

    func release(_ holder: Entity) {
        holders.removeAll { $0 === holder }
        if root.parent === holder, let last = holders.last { last.addChild(root) }
    }
}

// A baked room drawn with RealityKit that a `RealityRoomView` can show.
@MainActor
protocol RealityRoom: AnyObject {
    var views: RoomViewHolders { get }
}
