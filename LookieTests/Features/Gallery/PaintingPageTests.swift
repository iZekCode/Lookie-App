//
//  PaintingPageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct PaintingPageTests {
    @Test func startsWaitingForThePicture() {
        let page = PaintingPage(id: UUID())
        #expect(page.picture == .loading)
        #expect(page.removal == .idle)
        #expect(!page.isAsking)
        #expect(!page.isBusy)
    }

    @Test func aFoundPictureIsShownAndAMissingOneIsCalm() {
        var found = PaintingPage(id: UUID())
        found.pictureLoaded(found: true)
        #expect(found.picture == .shown)

        var missing = PaintingPage(id: UUID())
        missing.pictureLoaded(found: false)
        #expect(missing.picture == .missing)
    }

    @Test func askingRemovesNothingUntilYes() {
        var page = PaintingPage(id: UUID())
        page.askToRemove()
        #expect(page.isAsking)
        #expect(page.removal == .idle)
    }

    @Test func keepingClosesTheQuestionAndRemovesNothing() {
        var page = PaintingPage(id: UUID())
        page.askToRemove()
        page.keep()
        #expect(!page.isAsking)
        #expect(page.confirmRemoval() == nil)
        #expect(!page.isBusy)
    }

    @Test func yesGivesThisPaintingOnceAndStartsWorking() {
        let id = UUID()
        var page = PaintingPage(id: id)
        page.askToRemove()
        #expect(page.confirmRemoval() == id)
        #expect(page.isBusy)
        #expect(!page.isAsking)
        #expect(page.confirmRemoval() == nil)
    }

    @Test func yesWithoutAQuestionDoesNothing() {
        var page = PaintingPage(id: UUID())
        #expect(page.confirmRemoval() == nil)
        #expect(!page.isBusy)
    }

    @Test func aFinishedRemovalLeavesThePage() {
        var page = PaintingPage(id: UUID())
        page.askToRemove()
        _ = page.confirmRemoval()
        let leaves = page.removalFinished(succeeded: true)
        #expect(leaves)
    }

    @Test func aFailedRemovalStaysAndCanBeAskedAgain() {
        let id = UUID()
        var page = PaintingPage(id: id)
        page.askToRemove()
        _ = page.confirmRemoval()
        let leaves = page.removalFinished(succeeded: false)
        #expect(!leaves)
        #expect(page.removal == .failed)
        #expect(!page.isBusy)

        page.askToRemove()
        #expect(page.removal == .idle)
        #expect(page.confirmRemoval() == id)
    }

    @Test func cannotAskAgainWhileRemoving() {
        var page = PaintingPage(id: UUID())
        page.askToRemove()
        _ = page.confirmRemoval()
        page.askToRemove()
        #expect(!page.isAsking)
    }
}
