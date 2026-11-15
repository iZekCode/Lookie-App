//
//  RemovalAskTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct RemovalAskTests {
    @Test func startsQuiet() {
        var ask = RemovalAsk()
        #expect(!ask.isAsking)
        #expect(ask.confirm() == nil)
    }

    @Test func yesReturnsThePaintingOnce() {
        var ask = RemovalAsk()
        let id = UUID()
        ask.ask(about: id)
        #expect(ask.isAsking)
        #expect(ask.confirm() == id)
        #expect(ask.confirm() == nil)
        #expect(!ask.isAsking)
    }

    @Test func noRemovesNothing() {
        var ask = RemovalAsk()
        ask.ask(about: UUID())
        ask.cancel()
        #expect(!ask.isAsking)
        #expect(ask.confirm() == nil)
    }

    @Test func askingAgainAboutAnotherPaintingReplacesTheQuestion() {
        var ask = RemovalAsk()
        let second = UUID()
        ask.ask(about: UUID())
        ask.ask(about: second)
        #expect(ask.confirm() == second)
    }
}
