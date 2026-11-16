//
//  WallFrameTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct WallFrameTests {
    @Test func theGalleryFrameSizeIsKeptAtScaleOne() {
        let frame = WallFrame(id: "a", center: [0, 2], scale: 1, shape: .landscape)
        #expect(frame.size == GalleryRoomLayout.frameSize)
    }

    @Test func aPortraitFrameSwapsTheSides() {
        let landscape = WallFrame(id: "a", center: [0, 2], scale: 1, shape: .landscape)
        let portrait = WallFrame(id: "b", center: [0, 2], scale: 1, shape: .portrait)
        #expect(portrait.size.x == landscape.size.y)
        #expect(portrait.size.y == landscape.size.x)
        #expect(portrait.size.y > portrait.size.x)
    }

    @Test func scaleScalesBothSides() {
        let frame = WallFrame(id: "a", center: [0, 2], scale: 2, shape: .landscape)
        #expect(frame.size == GalleryRoomLayout.frameSize * 2)
    }
}
