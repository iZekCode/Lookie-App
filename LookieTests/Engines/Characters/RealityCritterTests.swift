//
//  RealityCritterTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import Testing
import simd
@testable import Lookie

@MainActor
struct RealityCritterTests {
    private func run(_ critter: RealityCritter, frames: Int, target: SIMD3<Float> = .zero, visible: Bool = true) {
        for _ in 0..<frames { critter.update(dt: 1.0 / 60, target: target, visible: visible, painting: false, beatPulse: 0) }
    }

    @Test(arguments: CritterKind.allCases)
    func hangsTheDesignersModel(kind: CritterKind) async {
        await RealityCastModels.shared.preload()
        let critter = RealityCritter(kind: kind, color: kind.signatureColor, at: .zero)
        #expect(critter.isHung)
        #expect(critter.root.findEntity(named: CastLook.look(for: kind).partName) != nil)
    }

    @Test func growsInFollowsAndHidesAway() async {
        await RealityCastModels.shared.preload()
        let critter = RealityCritter(kind: .bee, color: CritterKind.bee.signatureColor, at: .zero)
        run(critter, frames: 300, target: SIMD3(0.5, 0.2, 1))
        #expect(simd_distance(critter.position.value, SIMD3(0.5, 0.2, 1)) < 0.01)
        #expect(critter.root.isEnabled)
        run(critter, frames: 300, target: SIMD3(0.5, 0.2, 1), visible: false)
        #expect(!critter.root.isEnabled)
    }

    @Test func eachAnimalIsItsOwnCopy() async {
        await RealityCastModels.shared.preload()
        let a = RealityCastModels.shared.animal(for: .snail), b = RealityCastModels.shared.animal(for: .snail)
        #expect(a != nil && a?.entity !== b?.entity)
        #expect(a?.resting != nil && a?.moving != nil)
    }
}
