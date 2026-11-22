//
//  CalibrationModelsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit
import Testing
@testable import Lookie

@MainActor
struct CalibrationModelsTests {
    private func size(of entity: Entity) -> SIMD3<Float> {
        entity.visualBounds(relativeTo: entity).extents
    }

    private func models() async -> CalibrationModels {
        await CalibrationModels.shared.preload()
        return CalibrationModels.shared
    }

    @Test func beretIsFoundAndHasNoNet() async {
        let beret = await models().beret()
        #expect(beret != nil)
        #expect(beret?.findEntity(named: "ButterflyNet") == nil)
        #expect(beret?.findEntity(named: "Beret") != nil)
    }

    @Test func bucketIsFound() async {
        let bucket = await models().bucket()
        #expect(bucket?.findEntity(named: "Bucket_Body") != nil)
    }

    @Test func bucketIsUprightAndAboutNinetyCentimetresTall() async throws {
        let box = size(of: try #require(await models().bucket()))
        #expect(box.y > 0.8 && box.y < 1.6)
        #expect(box.y > box.z)
    }

    @Test func beretIsFlatterThanItIsWide() async throws {
        let box = size(of: try #require(await models().beret()))
        #expect(box.y < box.x)
        #expect(box.y < box.z)
    }

    @Test func standsOnItsBottomMiddle() async throws {
        let bucket = try #require(await models().bucket())
        let bounds = bucket.visualBounds(relativeTo: bucket)
        #expect(abs(bounds.min.y) < 0.001)
        #expect(abs(bounds.center.x) < 0.001 && abs(bounds.center.z) < 0.001)
    }

    @Test func eachCallIsAFreshCopy() async {
        let models = await models()
        #expect(models.beret() !== models.beret())
        #expect(models.bucket() !== models.bucket())
    }
}
