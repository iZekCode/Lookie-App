//
//  RoomViewHolders.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit

// A RealityKit room hangs from one holder at a time. Whoever draws it hands over a holder; the room moves into the newest holder, back to the one before when that one is let go, and off when none is left.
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
        guard root.parent === holder else { return }
        if let last = holders.last { last.addChild(root) } else { root.removeFromParent() }
    }
}

// A baked room drawn with RealityKit that a `RealityRoomView` can show.
@MainActor
protocol RealityRoom: AnyObject {
    var views: RoomViewHolders { get }
}
