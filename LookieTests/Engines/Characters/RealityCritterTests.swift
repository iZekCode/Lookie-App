//
//  RealityCritterTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import UIKit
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

    @Test(arguments: CritterKind.allCases)
    func hasARestingAndATravellingClip(kind: CritterKind) async throws {
        await RealityCastModels.shared.preload()
        let animal = try #require(RealityCastModels.shared.animal(for: kind))
        #expect(animal.resting != nil && animal.moving != nil)
    }

    @Test func theFrogFlattensAndWidensOnlyWhileItWipes() {
        let frog = RealityCritter(kind: .frog, color: nil, at: .zero), bee = RealityCritter(kind: .bee, color: nil, at: .zero)
        for critter in [frog, bee] { critter.appearAtOnce() }
        for critter in [frog, bee] { run(critter, frames: 200) }
        let frogAtRest = frog.drawnScale, beeAtRest = bee.drawnScale
        for critter in [frog, bee] {
            for _ in 0..<200 { critter.update(dt: 1.0 / 60, target: .zero, visible: true, painting: true, beatPulse: 0) }
        }
        #expect(frog.drawnScale / frogAtRest > bee.drawnScale / beeAtRest * 1.05)
    }

    @Test func eachAnimalIsItsOwnCopy() async {
        await RealityCastModels.shared.preload()
        let a = RealityCastModels.shared.animal(for: .snail), b = RealityCastModels.shared.animal(for: .snail)
        #expect(a != nil && a?.entity !== b?.entity)
        #expect(a?.resting != nil && a?.moving != nil)
    }

    @Test func boostingMakesColoursMoreVividAndLeavesGreysAlone() throws {
        var lit = PhysicallyBasedMaterial()
        lit.baseColor = .init(tint: UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1))
        var grey = PhysicallyBasedMaterial()
        grey.baseColor = .init(tint: UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1))
        let model = ModelEntity(mesh: .generateBox(size: 0.1), materials: [lit, grey])
        RealityCritter.saturate(model, by: 1.6)
        let materials = try #require(model.model?.materials as? [PhysicallyBasedMaterial])
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        materials[0].baseColor.tint.getRed(&r, green: &g, blue: &b, alpha: &a)
        #expect(r > 0.6 && b < 0.2)
        materials[1].baseColor.tint.getRed(&r, green: &g, blue: &b, alpha: &a)
        #expect(abs(r - 0.5) < 0.001 && abs(b - 0.5) < 0.001)
    }

    @Test func bothSidesOfTheWingsAreDrawn() async throws {
        await RealityCastModels.shared.preload()
        let animal = try #require(RealityCastModels.shared.animal(for: .butterfly))
        let wing = try #require(animal.entity.findEntity(named: "BF_Wing_L")?.children.first?.components[ModelComponent.self])
        let material = try #require(wing.materials.first as? PhysicallyBasedMaterial)
        #expect(material.faceCulling == .none)
    }
}
