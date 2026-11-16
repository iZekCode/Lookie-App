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
            #expect(kind.signatureColor == Paint.colors[kind.colorIndex])
        }
    }
}
