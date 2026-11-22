//
//  CalibrationSceneTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import Testing
@testable import Lookie

@MainActor
struct CalibrationSceneTests {
    private func critters() -> [CalibrationCritter] {
        var generator = SplitMix64(seed: 3)
        var ladybug = CalibrationCritter(kind: .ladybug, start: SIMD2(0.35, 0.5), using: &generator)
        var bee = CalibrationCritter(kind: .bee, start: SIMD2(0.62, 0.42), using: &generator)
        ladybug.isHeld = true
        ladybug.fistFrames = CalibrationFlow.fistFramesNeeded
        ladybug.bucket = 0
        bee.bucket = 1
        return [ladybug, bee]
    }

    private func update(_ scene: CalibrationScene, step: CalibrationStep, frames: Int = 30) {
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 2)
        for _ in 0..<frames {
            scene.update(dt: 1.0 / 60, aspect: 1.43, step: step, critters: critters(), fills: [fill, PaintBucketFill()],
                         bucketBases: [SIMD2(0.3, 0.9), SIMD2(0.7, 0.9)])
        }
    }

    @Test func showsOneAnimalForEachCritterAndTheBucketsOnlyWhileFilling() async {
        await CalibrationModels.shared.preload()
        await RealityCastModels.shared.preload()
        let scene = CalibrationScene()
        update(scene, step: .catching)
        let animals = ["LB_Rig", "Bee_Root"].compactMap { scene.root.findEntity(named: $0) }
        #expect(animals.count == 2)
        #expect(scene.root.findEntity(named: "PaintBucket")?.isEnabledInHierarchy == false)
        update(scene, step: .filling)
        #expect(scene.root.findEntity(named: "PaintBucket")?.isEnabledInHierarchy == true)
    }

    @Test func paintReadyBeforeTheFirstDropStillCoversTheLiquid() async throws {
        await CalibrationModels.shared.preload()
        await RealityCastModels.shared.preload()
        let scene = CalibrationScene()
        let bases = [SIMD2<Float>(0.3, 0.9), SIMD2<Float>(0.7, 0.9)]
        for _ in 0..<10 {
            scene.update(dt: 1.0 / 60, aspect: 1.43, step: .filling, critters: critters(), fills: [PaintBucketFill(), PaintBucketFill()],
                         bucketBases: bases)
        }
        var fill = PaintBucketFill()
        fill.pour(.ladybug, dt: 1)
        scene.update(dt: 1.0 / 60, aspect: 1.43, step: .filling, critters: critters(), fills: [fill, PaintBucketFill()], bucketBases: bases)
        let liquid = try #require(scene.root.findEntity(named: "liquid") as? ModelEntity)
        #expect(liquid.model?.materials.first is UnlitMaterial)
    }

    @Test func theHatShowsOnlyWithAHead() async {
        await CalibrationModels.shared.preload()
        let hat = CalibrationHatScene()
        hat.update(dt: 1.0 / 60, aspect: 1.43, step: .finding, head: nil, shoulderWidth: 0.2)
        #expect(hat.root.findEntity(named: "HatGroup")?.isEnabledInHierarchy == false)
        hat.update(dt: 1.0 / 60, aspect: 1.43, step: .finding, head: SIMD2(0.5, 0.4), shoulderWidth: 0.2)
        #expect(hat.root.findEntity(named: "HatGroup")?.isEnabledInHierarchy == true)
    }
}
