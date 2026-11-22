//
//  EffectsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import RealityKit
import Testing
@testable import Lookie

@MainActor
struct EffectsTests {
    @Test func aColorSplashSplashesDropletsThatFlyAwayAndLeave() {
        var lit = 0
        let effects = Effects { _ in lit += 1 }
        effects.colorSplash(at: SIMD3(0, 0, 0.3), color: Paint.colors[1])
        #expect(effects.flyingCount == 8)
        #expect(lit == 8)
        #expect(effects.root.children.count == 8 + 2)
        for _ in 0..<150 { effects.update(dt: 1.0 / 60) }
        #expect(effects.flyingCount == 0)
        #expect(effects.root.children.isEmpty)
    }

    @Test func dropsFallBackDown() throws {
        let effects = Effects()
        effects.colorSplash(at: .zero, color: Paint.colors[0])
        let drop = try #require(effects.root.children.first { $0.components.has(ModelComponent.self) })
        for _ in 0..<20 { effects.update(dt: 1.0 / 60) }
        let high = drop.position.y
        for _ in 0..<25 { effects.update(dt: 1.0 / 60) }
        #expect(drop.position.y < high)
    }
}
