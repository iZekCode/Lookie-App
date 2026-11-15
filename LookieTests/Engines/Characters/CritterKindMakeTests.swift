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
        for kind in CritterKind.allCases {
            let animal = kind.make(at: .zero)
            #expect(animal is CastCritter && animal.kind == kind)
        }
    }

    @Test func usesTheSignatureColourUnlessTold() {
        for kind in CritterKind.allCases {
            #expect(kind.make(at: .zero).color == kind.signatureColor)
        }
        #expect(CritterKind.bee.make(color: SIMD3(1, 0, 0), at: .zero).color == SIMD3(1, 0, 0))
    }

    @Test func startsAtTheGivenSpot() {
        #expect(CritterKind.snail.make(at: SIMD3(1, 2, 3)).bodyNode.simdPosition == SIMD3(1, 2, 3))
    }
}
