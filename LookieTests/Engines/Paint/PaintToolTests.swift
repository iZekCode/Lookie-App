//
//  PaintToolTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import Testing
import Foundation
import simd
@testable import Lookie

struct PaintToolTests {
    @Test func eachPaintingToolHasItsOwnColourAndTheFrogHasNone() {
        #expect(PaintTool.allCases.map(\.colorIndex) == [0, 1, 3, 4, nil])
        #expect(PaintTool.allCases.filter(\.wipes) == [.frog])
        #expect(PaintTool.frog.dabs(from: .zero, to: SIMD2(1, 0), radius: 0.1, speed: 1).isEmpty)
    }

    @Test func theNumbersInOldPaintingsKeepTheirCharacter() throws {
        #expect(PaintTool.allCases.map(\.rawValue) == [0, 1, 2, 3, 4])
        let old = try JSONDecoder().decode([PaintTool].self, from: Data("[0,1,2,3]".utf8))
        #expect(old == [.ladybug, .butterfly, .bee, .snail])
    }

    @Test func toolAndCharacterShareTheColour() {
        for tool in PaintTool.allCases {
            #expect(tool.color == tool.critterKind.signatureColor)
        }
    }

    @Test func castFollowsToolOrder() {
        #expect(CritterKind.gardenCast == PaintTool.allCases.map(\.critterKind))
        #expect(CritterKind.painters == PaintTool.allCases.filter { !$0.wipes }.map(\.critterKind))
    }

    @Test func snailPaintsBroaderThanLadybug() {
        let a = SIMD2<Float>(0, 0), b = SIMD2<Float>(1, 0)
        let ladybug = PaintTool.ladybug.dabs(from: a, to: b, radius: 0.1, speed: 1)
        let snail = PaintTool.snail.dabs(from: a, to: b, radius: 0.1, speed: 1)
        #expect(ladybug.count == 1 && snail.count == 1)
        #expect(snail[0].radius > ladybug[0].radius)
        #expect(ladybug[0].style == .oil)
    }
}
