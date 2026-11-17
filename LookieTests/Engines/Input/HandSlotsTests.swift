//
//  HandSlotsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import Testing
@testable import Lookie

struct HandSlotsTests {
    @Test func aLoneHandGoesByWhichHalfItIsIn() {
        #expect(HandSlots.place(newX: 0.3, existing: nil).slot == 0)
        #expect(HandSlots.place(newX: 0.7, existing: nil).slot == 1)
    }

    @Test func aHandOnTheRightOfTheFollowedOneTakesTheRightSlot() {
        let placed = HandSlots.place(newX: 0.4, existing: (slot: 0, x: 0.2))
        #expect(placed.slot == 1 && !placed.existingMoves)
    }

    @Test func aHandOnTheLeftOfTheFollowedOneTakesTheLeftSlot() {
        let placed = HandSlots.place(newX: 0.1, existing: (slot: 1, x: 0.3))
        #expect(placed.slot == 0 && !placed.existingMoves)
    }

    @Test func theFollowedHandStepsAsideWhenTheNewOneBelongsOnItsSide() {
        let placed = HandSlots.place(newX: 0.1, existing: (slot: 0, x: 0.3))
        #expect(placed.slot == 0 && placed.existingMoves)
        let other = HandSlots.place(newX: 0.9, existing: (slot: 1, x: 0.6))
        #expect(other.slot == 1 && other.existingMoves)
    }

    @Test func handsTooCloseToTellApartTakeTheOtherSlot() {
        let placed = HandSlots.place(newX: 0.52, existing: (slot: 1, x: 0.5))
        #expect(placed.slot == 0 && !placed.existingMoves)
    }
}
