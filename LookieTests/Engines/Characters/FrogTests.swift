//
//  FrogTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct FrogTests {
    private func run(_ critter: Critter, frames: Int, target: SIMD3<Float> = .zero, painting: Bool = false,
                     beatPulse: Float = 0) {
        for _ in 0..<frames {
            critter.update(dt: 1.0 / 60, target: target, visible: true, painting: painting, beatPulse: beatPulse)
        }
    }

    @Test func isTheGreenFrog() {
        let frog = Frog(at: .zero)
        #expect(frog.kind == .frog)
        #expect(frog.color == CritterKind.frog.signatureColor)
        #expect(frog.eyes.count == 2)
    }

    @Test func staysFacingYouWhenItTravels() {
        let frog = Frog(at: .zero)
        run(frog, frames: 60, target: SIMD3(3, 0, 0))
        #expect(frog.side == 0)
    }

    @Test func followsAGentlerSpringThanTheBase() {
        let frog = Frog(at: .zero)
        let base = Critter(kind: .frog, color: Paint.colors[4], at: .zero)
        #expect(frog.followStiffness < base.followStiffness)
        #expect(frog.followDamping < base.followDamping)
    }

    @Test func throatPuffsOnTheBeat() {
        let frog = Frog(at: .zero)
        let belly = frog.squashNode.childNodes.first { $0.simdPosition == SIMD3(0, -0.09, 0.09) }
        run(frog, frames: 5)
        let calm = belly?.simdScale.y ?? 0
        run(frog, frames: 3, beatPulse: 1)
        #expect((belly?.simdScale.y ?? 0) > calm)
    }

    @Test func backLegsSwingOutWhenItMovesSideways() {
        let frog = Frog(at: .zero)
        let leg = frog.squashNode.childNodes.first { $0.simdPosition.x > 0.18 }
        run(frog, frames: 120)
        let resting = abs(leg?.simdEulerAngles.z ?? 0)
        run(frog, frames: 8, target: SIMD3(4, 0, 0))
        #expect(abs(leg?.simdEulerAngles.z ?? 0) > resting)
    }

    @Test func paintsOnePlainDab() {
        let frog = Frog(at: .zero)
        #expect(frog.dabs(from: SIMD2(0, 0), to: SIMD2(1, 0), radius: 0.1, speed: 2).count == 1)
    }
}
