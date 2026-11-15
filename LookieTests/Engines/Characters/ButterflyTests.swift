//
//  ButterflyTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Lookie

@MainActor
struct ButterflyTests {
    private func run(_ critter: Critter, frames: Int, target: SIMD3<Float> = .zero, painting: Bool = false) {
        for _ in 0..<frames {
            critter.update(dt: 1.0 / 60, target: target, visible: true, painting: painting, beatPulse: 0)
        }
    }

    @Test func isTheBlueButterfly() {
        let butterfly = Butterfly(at: .zero)
        #expect(butterfly.kind == .butterfly)
        #expect(butterfly.color == CritterKind.butterfly.signatureColor)
        #expect(butterfly.eyes.count == 2)
    }

    @Test func flapsFasterWhilePainting() {
        let butterfly = Butterfly(at: .zero)
        run(butterfly, frames: 180)
        let resting = butterfly.flapRate
        run(butterfly, frames: 180, painting: true)
        #expect(butterfly.flapRate > resting * 2)
    }

    @Test func wingsNarrowAndWidenWhenFlapping() {
        let butterfly = Butterfly(at: .zero)
        var narrowest = Float.infinity
        var widest: Float = 0
        for _ in 0..<300 {
            run(butterfly, frames: 1)
            narrowest = min(narrowest, butterfly.wingOpen)
            widest = max(widest, butterfly.wingOpen)
        }
        #expect(narrowest < 0.1)
        #expect(widest > 0.9)
    }

    @Test func bobsMoreThanTheBase() {
        let butterfly = Butterfly(at: .zero)
        let base = Critter(kind: .butterfly, color: Paint.colors[1], at: .zero)
        var maxButterfly: Float = 0
        var maxBase: Float = 0
        for _ in 0..<300 {
            run(butterfly, frames: 1)
            run(base, frames: 1)
            maxButterfly = max(maxButterfly, abs(butterfly.bodyNode.simdPosition.y))
            maxBase = max(maxBase, abs(base.bodyNode.simdPosition.y))
        }
        #expect(maxButterfly > maxBase)
    }

    @Test func banksTowardItsTravel() {
        let butterfly = Butterfly(at: .zero)
        run(butterfly, frames: 40, target: SIMD3(3, 0, 0))
        #expect(butterfly.side > 0.1)
    }

    @Test func paintsOnePlainDab() {
        let butterfly = Butterfly(at: .zero)
        let dabs = butterfly.dabs(from: SIMD2(0, 0), to: SIMD2(1, 0), radius: 0.1, speed: 2)
        #expect(dabs.count == 1)
    }
}
