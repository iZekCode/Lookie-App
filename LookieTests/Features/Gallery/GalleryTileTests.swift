//
//  GalleryTileTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct GalleryTileTests {
    @Test func templatePaintingGetsAStar() {
        let tile = GalleryTile(Painting(templateID: "cat", paintedAt: Date(timeIntervalSince1970: 0)))
        #expect(tile.hasStar)
    }

    @Test func freePaintingGetsNoStar() {
        let tile = GalleryTile(Painting(paintedAt: Date(timeIntervalSince1970: 0)))
        #expect(!tile.hasStar)
    }

    @Test func tileKeepsIdAndDate() {
        let painting = Painting(paintedAt: Date(timeIntervalSince1970: 42))
        let tile = GalleryTile(painting)
        #expect(tile.id == painting.id)
        #expect(tile.paintedAt == painting.paintedAt)
    }
}
