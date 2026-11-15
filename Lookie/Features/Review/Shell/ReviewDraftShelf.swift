//
//  ReviewDraftShelf.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Holds unsaved paintings by id while the review page is open, because a route carries ids only.
@MainActor
final class ReviewDraftShelf {
    static let shared = ReviewDraftShelf()

    private var drafts: [UUID: ReviewDraft] = [:]

    func put(_ draft: ReviewDraft) { drafts[draft.id] = draft }

    func draft(for id: UUID) -> ReviewDraft? { drafts[id] }

    func remove(_ id: UUID) { drafts[id] = nil }
}
