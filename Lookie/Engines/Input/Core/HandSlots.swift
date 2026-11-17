//
//  HandSlots.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

// Decides which character a hand that just showed up steers: the hand on the left of the picture steers the left character (slot 0) and the one on the right steers the right one (slot 1).
nonisolated enum HandSlots {
    // Hands closer together than this (in picture widths) are not told apart by their place.
    static let margin: Float = 0.1

    // `existing` is the hand already followed (its slot and where it is), if any. Returns the new hand's slot, and whether the followed hand has to take the other slot because the new one belongs on its side.
    static func place(newX: Float, existing: (slot: Int, x: Float)?) -> (slot: Int, existingMoves: Bool) {
        guard let existing else { return (newX < 0.5 ? 0 : 1, false) }
        let slot: Int
        if newX < existing.x - margin {
            slot = 0
        } else if newX > existing.x + margin {
            slot = 1
        } else {
            slot = 1 - existing.slot
        }
        return (slot, slot == existing.slot)
    }
}
