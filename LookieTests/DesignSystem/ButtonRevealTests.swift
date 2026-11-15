//
//  ButtonRevealTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct ButtonRevealTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)

    @Test func theButtonsStartHidden() {
        #expect(!ButtonReveal().isShown(at: start))
    }

    @Test func aTapShowsThemAndAnotherTapHidesThem() {
        var reveal = ButtonReveal()
        reveal.tap(at: start)
        #expect(reveal.isShown(at: start))
        reveal.tap(at: start.addingTimeInterval(1))
        #expect(!reveal.isShown(at: start.addingTimeInterval(1)))
    }

    @Test func theyHideByThemselvesAfterFiveSeconds() {
        var reveal = ButtonReveal()
        reveal.tap(at: start)
        #expect(reveal.isShown(at: start.addingTimeInterval(4.9)))
        #expect(!reveal.isShown(at: start.addingTimeInterval(5)))
    }

    @Test func aTapAfterTheyHidByThemselvesShowsThemAgain() {
        var reveal = ButtonReveal()
        reveal.tap(at: start)
        reveal.tap(at: start.addingTimeInterval(6))
        #expect(reveal.isShown(at: start.addingTimeInterval(6)))
        #expect(reveal.hidesAt == start.addingTimeInterval(11))
    }

    @Test func pressingAButtonKeepsThemUpForAnotherWait() {
        var reveal = ButtonReveal()
        reveal.tap(at: start)
        reveal.keepUp(at: start.addingTimeInterval(4))
        #expect(reveal.isShown(at: start.addingTimeInterval(8.9)))
        #expect(!reveal.isShown(at: start.addingTimeInterval(9)))
    }

    @Test func pressingWhileHiddenDoesNotShowThem() {
        var reveal = ButtonReveal()
        reveal.keepUp(at: start)
        #expect(!reveal.isShown(at: start))
    }

    @Test func hideTakesThemAwayAtOnce() {
        var reveal = ButtonReveal()
        reveal.tap(at: start)
        reveal.hide()
        #expect(!reveal.isShown(at: start))
    }
}
