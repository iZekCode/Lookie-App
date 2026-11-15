//
//  PlaygroundShelfTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Testing
@testable import Lookie

@MainActor
struct PlaygroundShelfTests {
    @Test func theKeptPaintingComesBackOnceForTheSamePicture() {
        let shelf = PlaygroundShelf()
        let playground = Playground(templateID: "tree", pixelsAcross: 256)
        shelf.put(playground)

        #expect(shelf.take(templateID: "tree") === playground)
        #expect(playground.comesBack)
        #expect(shelf.take(templateID: "tree") == nil)
    }

    @Test func anotherPictureOrAClearStartsFresh() {
        let shelf = PlaygroundShelf()
        shelf.put(Playground(templateID: "tree", pixelsAcross: 256))
        #expect(shelf.take(templateID: "house") == nil)

        shelf.put(Playground(templateID: "tree", pixelsAcross: 256))
        shelf.clear()
        #expect(shelf.take(templateID: "tree") == nil)
    }
}
