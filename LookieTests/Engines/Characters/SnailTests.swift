//
//  SnailTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct SnailTests {
    private func run(_ critter: Critter, frames: Int, target: SIMD3<Float> = .zero, painting: Bool = false) {
        for _ in 0..<frames {
            critter.update(dt: 1.0 / 60, target: target, visible: true, painting: painting, beatPulse: 0)
        }
    }

    @Test func isTheOrangeSnail() {
        let snail = Snail(at: .zero)
        #expect(snail.kind == .snail)
        #expect(snail.color == CritterKind.snail.signatureColor)
        #expect(snail.eyes.count == 2)
    }

    @Test func itsEyesSitOnTheStalks() {
        let snail = Snail(at: .zero)
        for eye in snail.eyes {
            #expect(eye.root.parent?.parent?.parent != nil)
        }
        #expect(snail.squashNode.childNodes.contains { $0.childNodes.contains { $0.geometry is SCNCapsule } })
    }

    @Test func alwaysShowsItsSideEvenAtRest() {
        let snail = Snail(at: .zero)
        run(snail, frames: 60)
        let rest = snail.leanNode.simdOrientation
        #expect(abs(rest.angle) > 0.2)
    }

    @Test func turnsAroundWhenItTravelsLeft() {
        let snail = Snail(at: .zero)
        run(snail, frames: 120)
        let facingRight = snail.leanNode.simdOrientation
        var turned = false
        for _ in 0..<180 {
            run(snail, frames: 1, target: SIMD3(-3, 0, 0))
            if simd_dot(facingRight.vector, snail.leanNode.simdOrientation.vector) < 0.6 { turned = true }
        }
        #expect(turned)
    }

    @Test func isSlowerAndHeavierThanTheBase() {
        let snail = Snail(at: .zero)
        let base = Critter(kind: .snail, color: Paint.colors[3], at: .zero)
        #expect(snail.followStiffness < base.followStiffness)
        #expect(snail.leanAmount < base.leanAmount)
    }

    @Test func aSuddenStartFlingsTheShell() {
        let snail = Snail(at: .zero)
        run(snail, frames: 120)
        let shell = snail.squashNode.childNodes.first { $0.simdPosition == SIMD3(-0.04, -0.04, -0.02) }
        let calm = simd_length(shell?.simdEulerAngles ?? .zero)
        var wobbled: Float = calm
        for _ in 0..<20 {
            run(snail, frames: 1, target: SIMD3(6, 0, 0))
            wobbled = max(wobbled, simd_length(shell?.simdEulerAngles ?? .zero))
        }
        #expect(wobbled > calm)
    }

    @Test func paintsOnePlainDab() {
        let snail = Snail(at: .zero)
        #expect(snail.dabs(from: SIMD2(0, 0), to: SIMD2(1, 0), radius: 0.1, speed: 2).count == 1)
    }
}
