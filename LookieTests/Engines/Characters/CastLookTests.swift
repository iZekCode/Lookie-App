//
//  CastLookTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Testing
@testable import Lookie

struct CastLookTests {
    @Test func everyKindNamesItsOwnPartAndIsDrawnBigEnoughToSee() {
        let names = CritterKind.allCases.map { CastLook.look(for: $0).partName }
        #expect(Set(names).count == CritterKind.allCases.count)
        for kind in CritterKind.allCases {
            let look = CastLook.look(for: kind)
            #expect(look.scale > 0.1 && look.scale < 0.4)
            #expect(look.followStiffness > 0 && look.followDamping > 0)
        }
    }

    @Test func onlyTheFrogComesFromItsOwnFiles() {
        for kind in CritterKind.allCases {
            let look = CastLook.look(for: kind)
            let name = kind == .frog ? "frog" : "animal"
            #expect(look.restingFile == "\(name)_idle")
            #expect(look.movingFile == "\(name)_move")
        }
    }

    @Test func theSnailFollowsMoreSlowlyThanTheOthers() {
        let snail = CastLook.look(for: .snail).followStiffness
        for kind in CritterKind.allCases where kind != .snail {
            #expect(CastLook.look(for: kind).followStiffness > snail)
        }
    }

    @Test func showsTheMoveClipOnlyWhenTravelling() {
        #expect(CastLook.moveBlend(speed: 0) == 0)
        #expect(CastLook.moveBlend(speed: 0.1) == 0)
        #expect(CastLook.moveBlend(speed: 5) == 1)
        let half = CastLook.moveBlend(speed: 0.6)
        #expect(half > 0 && half < 1)
    }
}
