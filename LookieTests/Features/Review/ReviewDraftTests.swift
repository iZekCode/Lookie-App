//
//  ReviewDraftTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import Lookie

struct ReviewDraftTests {
    @Test func theSavedPaintingKeepsTheDraftIdAndIsDatedByItsEnd() {
        let end = Date(timeIntervalSince1970: 1_300)
        let id = UUID()
        let draft = ReviewDraft.sample(templateID: "cat", now: end, id: id)

        #expect(draft.painting.id == id)
        #expect(draft.painting.templateID == "cat")
        #expect(draft.painting.paintedAt == end)
        #expect(draft.painting.deletedAt == nil)
    }

    @Test func aPaintingMadeByTouchHasNoStats() {
        var draft = ReviewDraft.sample()
        draft.stats = nil
        #expect(draft.stats == nil)
    }

    @Test func theSamplePicturesShareOneSize() {
        let photos = ReviewDraft.sample().photos
        #expect(photos.whole.width == photos.paint.width && photos.whole.width == photos.canvas.width)
        #expect(photos.whole.height == photos.paint.height && photos.whole.height == photos.canvas.height)
    }
}
