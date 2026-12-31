//
//  WipeBookTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import Testing
import simd
@testable import Lookie

struct WipeBookTests {
    @Test func piecesJoinWithoutAGap() {
        var book = WipeBook()
        #expect(book.from(slot: 0, at: SIMD2(1, 1)) == SIMD2(1, 1))
        book.moved(slot: 0, to: SIMD2(1, 1))
        #expect(book.from(slot: 0, at: SIMD2(4, 1)) == SIMD2(1, 1))
        #expect(book.from(slot: 1, at: SIMD2(4, 1)) == SIMD2(4, 1))
    }

    @Test func aTapIsNotAWipe() {
        var book = WipeBook()
        let tap = (0..<8).map { _ in book.hold(slot: 0, dt: 1.0 / 60) }
        #expect(!tap.contains(true))
        book.finish(slot: 0)
        let long = (0..<30).map { _ in book.hold(slot: 0, dt: 1.0 / 60) }
        #expect(long.first == false && long.last == true)
    }

    @Test func onlyAStartedWipeCounts() {
        var book = WipeBook()
        book.moved(slot: 0, to: .zero)
        #expect(!book.isWiping(slot: 0))
        let answer1 = book.finish(slot: 0)
        #expect(!answer1)
        book.start(slot: 0)
        #expect(book.activeSlots == [0])
        let answer2 = book.finish(slot: 0)
        #expect(answer2)
        #expect(book.activeSlots.isEmpty)
    }
}
