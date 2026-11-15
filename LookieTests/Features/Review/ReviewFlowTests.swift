//
//  ReviewFlowTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ReviewFlowTests {
    @Test func startsByChoosing() {
        let flow = ReviewFlow()
        #expect(flow.step == .choosing)
        #expect(flow.canChoose)
        #expect(!flow.isBusy)
    }

    @Test func savingStartsTheSaveOnce() {
        var flow = ReviewFlow()
        let started1 = flow.choose(.save)
        #expect(started1)
        #expect(flow.step == .saving)
        #expect(flow.isBusy)
        let started2 = flow.choose(.save)
        #expect(!started2)
        let started3 = flow.choose(.again)
        #expect(!started3)
        #expect(flow.step == .saving)
    }

    @Test func aSavedPaintingFinishesWithItsId() {
        var flow = ReviewFlow()
        let id = UUID()
        _ = flow.choose(.save)
        flow.saveSucceeded(id: id)
        #expect(flow.step == .finished(.saved(id)))
        #expect(!flow.canChoose)
    }

    @Test func aFailedSaveCanBeTriedAgainOrLeft() {
        var flow = ReviewFlow()
        _ = flow.choose(.save)
        flow.saveFailed()
        #expect(flow.step == .failed)
        #expect(flow.canChoose)
        let started4 = flow.choose(.save)
        #expect(started4)
        #expect(flow.step == .saving)

        var other = ReviewFlow()
        _ = other.choose(.save)
        other.saveFailed()
        let started5 = other.choose(.again)
        #expect(!started5)
        #expect(other.step == .finished(.again))
    }

    @Test func againFinishesWithoutASave() {
        var flow = ReviewFlow()
        let started6 = flow.choose(.again)
        #expect(!started6)
        #expect(flow.step == .finished(.again))
        let started7 = flow.choose(.save)
        #expect(!started7)
    }

    @Test func discardFinishesWithoutASave() {
        var flow = ReviewFlow()
        let started = flow.choose(.discard)
        #expect(!started)
        #expect(flow.step == .finished(.discarded))
        let again = flow.choose(.save)
        #expect(!again)
    }

    @Test func resultsOutsideASaveAreIgnored() {
        var flow = ReviewFlow()
        flow.saveSucceeded(id: UUID())
        flow.saveFailed()
        #expect(flow.step == .choosing)
    }

    @Test func choicesAreNamedAfterTheirButtonIds() {
        #expect(ReviewChoice(rawValue: "save") == .save)
        #expect(ReviewChoice(rawValue: "again") == .again)
        #expect(ReviewChoice(rawValue: "x") == nil)
    }
}
