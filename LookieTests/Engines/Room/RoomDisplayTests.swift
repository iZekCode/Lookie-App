//
//  RoomDisplayTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Foundation
import RealityKit
import Testing
@testable import Lookie

@MainActor
struct RoomDisplayTests {
    private final class Room: RealityRoom {
        let views = RoomViewHolders(root: Entity())
    }

    @Test func showsNothingUntilAPageAsks() {
        #expect(RoomDisplay().room == nil)
    }

    @Test func theNewestPageWinsAndTheOneBeforeComesBack() {
        let display = RoomDisplay()
        let home = Room(), gallery = Room()
        let first = UUID(), second = UUID()
        display.show(home, token: first)
        display.show(gallery, token: second)
        #expect(display.room === gallery)
        display.hide(token: second)
        #expect(display.room === home)
        display.hide(token: first)
        #expect(display.room == nil)
    }

    @Test func aNewPageThatAppearsBeforeTheOldOneLeavesKeepsItsRoom() {
        let display = RoomDisplay()
        let gallery = Room(), wall = Room()
        let old = UUID(), new = UUID()
        display.show(gallery, token: old)
        display.show(wall, token: new)
        display.hide(token: old)
        #expect(display.room === wall)
    }

    @Test func twoPagesCanAskForTheSameRoom() {
        let display = RoomDisplay()
        let gallery = Room()
        let old = UUID(), new = UUID()
        display.show(gallery, token: old)
        display.show(gallery, token: new)
        display.hide(token: old)
        #expect(display.room === gallery)
    }
}
