//
//  LadybugTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct LadybugTests {
    private func run(_ critter: Critter, frames: Int, target: SIMD3<Float> = .zero, painting: Bool = false,
                     beatPulse: Float = 0) {
        for _ in 0..<frames {
            critter.update(dt: 1.0 / 60, target: target, visible: true, painting: painting, beatPulse: beatPulse)
        }
    }

    @Test func isTheRedLadybug() {
        let ladybug = Ladybug(at: .zero)
        #expect(ladybug.kind == .ladybug)
        #expect(ladybug.color == CritterKind.ladybug.signatureColor)
        #expect(ladybug.eyes.count == 2)
    }

    @Test func legsLieFlatAndPaintWhilePressing() {
        let ladybug = Ladybug(at: .zero)
        run(ladybug, frames: 180, target: SIMD3(0, 0, CanvasLayout.paintHoverZ), painting: true)
        let dabs = ladybug.dabs(from: .zero, to: .zero, radius: 0.085, speed: 0)
        #expect(dabs.count > 1)
        #expect(dabs.allSatisfy { $0.style.nca == 1 })
    }

    @Test func theBodyAloneIsTheBrushBeforeTheLegsTouch() {
        let ladybug = Ladybug(at: .zero)
        let dabs = ladybug.dabs(from: SIMD2(0, 0), to: SIMD2(1, 0), radius: 0.1, speed: 2)
        #expect(dabs.count == 1)
        #expect(abs(dabs[0].radius - 0.1 * Ladybug.bodyBrush) < 1e-5)
    }

    @Test func holdingStillStartsTheOoze() {
        let ladybug = Ladybug(at: .zero)
        #expect(ladybug.holdProgress == nil)
        run(ladybug, frames: 120, target: SIMD3(0, 0, CanvasLayout.paintHoverZ), painting: true)
        #expect(ladybug.holdProgress != nil)
        let dabs = ladybug.dabs(from: .zero, to: .zero, radius: 0.085, speed: 0)
        #expect(dabs.contains { $0.style.amount != nil })
    }

    @Test func movingAgainStopsTheOoze() {
        let ladybug = Ladybug(at: .zero)
        run(ladybug, frames: 120, target: SIMD3(0, 0, CanvasLayout.paintHoverZ), painting: true)
        run(ladybug, frames: 20, target: SIMD3(4, 0, CanvasLayout.paintHoverZ), painting: true)
        #expect(ladybug.holdProgress == nil)
    }

    @Test func shellLiftsOnTheBeat() {
        let ladybug = Ladybug(at: .zero)
        run(ladybug, frames: 30)
        let closed = ladybug.wingOpen
        run(ladybug, frames: 10, beatPulse: 1)
        #expect(ladybug.wingOpen > closed + 0.3)
    }

    @Test func facesItsTravelAndSettlesBack() {
        let ladybug = Ladybug(at: .zero)
        run(ladybug, frames: 40, target: SIMD3(3, 0, 0))
        #expect(ladybug.side > 0.1)
        run(ladybug, frames: 300, target: SIMD3(3, 0, 0))
        #expect(abs(ladybug.side) < 0.05)
    }
}
