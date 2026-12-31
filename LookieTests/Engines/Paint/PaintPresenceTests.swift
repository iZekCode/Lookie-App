//
//  PaintPresenceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import Testing
@testable import Lookie

struct PaintPresenceTests {
    private func map(_ revision: Int, empty: Bool) -> PaintMap {
        PaintMap(revision: revision, columns: 1, painted: [!empty], topLeft: .zero, tile: 1)
    }

    @Test func startsBlankAndPaintFillsIt() {
        var presence = PaintPresence()
        #expect(presence.isBlank)
        presence.painted(revision: 3)
        #expect(!presence.isBlank && !presence.needsMap)
    }

    @Test func aWipeAloneNeverMakesItBlankOnlyTheMapDoes() {
        var presence = PaintPresence()
        presence.painted(revision: 3)
        presence.wiped(revision: 8)
        #expect(!presence.isBlank && presence.needsMap)
        let answer1 = presence.read(map(9, empty: false))
        #expect(!answer1)
        #expect(!presence.isBlank && !presence.needsMap)
        presence.wiped(revision: 20)
        let answer2 = presence.read(map(21, empty: true))
        #expect(answer2)
        #expect(presence.isBlank && !presence.needsMap)
    }

    @Test func aMapFromBeforeTheLastPaintIsIgnored() {
        var presence = PaintPresence()
        presence.painted(revision: 3)
        presence.wiped(revision: 4)
        presence.painted(revision: 6)
        let answer3 = presence.read(map(6, empty: true))
        #expect(!answer3)
        #expect(!presence.isBlank)
    }

    @Test func undoBringsThePaintBackAndOldMapsDoNotCount() {
        var presence = PaintPresence()
        presence.painted(revision: 3)
        let before = presence
        presence.wiped(revision: 4)
        let answer4 = presence.read(map(5, empty: true))
        #expect(answer4)
        presence.restore(before, revision: 9)
        #expect(!presence.isBlank)
        presence.wiped(revision: 10)
        let answer5 = presence.read(map(9, empty: true))
        #expect(!answer5)
        #expect(!presence.isBlank)
    }

    @Test func wipingABlankCanvasChangesNothing() {
        var presence = PaintPresence()
        presence.wiped(revision: 2)
        #expect(presence == PaintPresence())
    }
}
