//
//  CritterKindTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct CritterKindTests {
    @Test func colourIndexMatchesThePaintTool() {
        for tool in PaintTool.allCases {
            #expect(tool.critterKind.colorIndex == tool.colorIndex)
        }
    }

    @Test func signatureColourIsThePaintColourAtThatIndex() {
        for kind in CritterKind.allCases {
            #expect(kind.signatureColor == kind.colorIndex.map { Paint.colors[$0] })
            #expect(kind.pigment == kind.colorIndex.map(Paint.pigment))
        }
    }

    @Test func onlyTheFrogCarriesNoPaint() {
        #expect(CritterKind.frog.colorIndex == nil)
        #expect(CritterKind.frog.pigment == nil)
        #expect(CritterKind.painters == CritterKind.gardenCast.filter { $0 != .frog })
        #expect(CritterKind.painters.allSatisfy { $0.colorIndex != nil })
    }

    @Test func theFrogStandsLastAndTheOldNumbersStay() {
        #expect(CritterKind.gardenCast == [.ladybug, .butterfly, .bee, .snail, .frog])
        #expect(CritterKind.gardenCast.map(\.rawValue) == [7, 8, 10, 1, 11])
    }
}
