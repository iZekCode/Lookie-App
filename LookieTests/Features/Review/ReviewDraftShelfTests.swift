//
//  ReviewDraftShelfTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct ReviewDraftShelfTests {
    @Test func aDraftComesBackByIdUntilItIsRemoved() {
        let shelf = ReviewDraftShelf()
        let draft = ReviewDraft.sample()
        #expect(shelf.draft(for: draft.id) == nil)

        shelf.put(draft)
        #expect(shelf.draft(for: draft.id)?.id == draft.id)

        shelf.remove(draft.id)
        #expect(shelf.draft(for: draft.id) == nil)
    }

    @Test func draftsDoNotMixUp() {
        let shelf = ReviewDraftShelf()
        let first = ReviewDraft.sample(templateID: "a")
        let second = ReviewDraft.sample(templateID: "b")
        shelf.put(first)
        shelf.put(second)
        #expect(shelf.draft(for: first.id)?.templateID == "a")
        #expect(shelf.draft(for: second.id)?.templateID == "b")
    }
}
