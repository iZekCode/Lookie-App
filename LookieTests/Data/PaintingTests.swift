//
//  PaintingTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct PaintingTests {
    @Test func newPaintingIsFreeformAndLive() {
        let p = Painting(paintedAt: Date(timeIntervalSince1970: 0))
        #expect(p.templateID == nil)
        #expect(!p.isDeleted)
    }

    @Test func tombstoneMarksDeleted() {
        var p = Painting(paintedAt: Date(timeIntervalSince1970: 0))
        p.deletedAt = Date(timeIntervalSince1970: 10)
        #expect(p.isDeleted)
    }

    @Test func idsAreUnique() {
        let date = Date(timeIntervalSince1970: 0)
        #expect(Painting(paintedAt: date).id != Painting(paintedAt: date).id)
    }

    @Test func codableRoundTrip() throws {
        let p = Painting(templateID: "quest-rocket", paintedAt: Date(timeIntervalSince1970: 100))
        let data = try JSONEncoder().encode(p)
        #expect(try JSONDecoder().decode(Painting.self, from: data) == p)
    }
}
