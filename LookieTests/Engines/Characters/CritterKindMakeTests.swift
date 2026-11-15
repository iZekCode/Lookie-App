//
//  CritterKindMakeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct CritterKindMakeTests {
    @Test func makesTheMatchingAnimalForEveryKind() {
        let ladybug = CritterKind.ladybug.make(at: .zero)
        let butterfly = CritterKind.butterfly.make(at: .zero)
        let frog = CritterKind.frog.make(at: .zero)
        let snail = CritterKind.snail.make(at: .zero)
        #expect(ladybug is Ladybug && ladybug.kind == .ladybug)
        #expect(butterfly is Butterfly && butterfly.kind == .butterfly)
        #expect(frog is Frog && frog.kind == .frog)
        #expect(snail is Snail && snail.kind == .snail)
    }

    @Test func usesTheSignatureColourUnlessTold() {
        for kind in CritterKind.allCases {
            #expect(kind.make(at: .zero).color == kind.signatureColor)
        }
        #expect(CritterKind.frog.make(color: SIMD3(1, 0, 0), at: .zero).color == SIMD3(1, 0, 0))
    }

    @Test func startsAtTheGivenSpot() {
        #expect(CritterKind.snail.make(at: SIMD3(1, 2, 3)).bodyNode.simdPosition == SIMD3(1, 2, 3))
    }
}
