//
//  CalibrationModelsTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import Testing
@testable import Lookie

@MainActor
struct CalibrationModelsTests {
    private func size(of node: SCNNode) -> SCNVector3 {
        let (low, high) = node.boundingBox
        return SCNVector3(high.x - low.x, high.y - low.y, high.z - low.z)
    }

    @Test func beretIsFoundAndHasNoNet() {
        let beret = CalibrationModels.shared.beret()
        #expect(beret != nil)
        #expect(beret?.childNode(withName: "ButterflyNet", recursively: true) == nil)
        #expect(beret?.childNode(withName: "Beret", recursively: true) != nil)
    }

    @Test func bucketIsFound() {
        #expect(CalibrationModels.shared.bucket() != nil)
        #expect(CalibrationModels.shared.bucket()?.childNode(withName: "Bucket_Body", recursively: true) != nil)
    }

    @Test func bucketIsUprightAndAboutNinetyCentimetresTall() throws {
        let box = size(of: try #require(CalibrationModels.shared.bucket()))
        #expect(box.y > 0.8 && box.y < 1.6)
        #expect(box.y > box.z)
    }

    @Test func beretIsFlatterThanItIsWide() throws {
        let box = size(of: try #require(CalibrationModels.shared.beret()))
        #expect(box.y < box.x)
        #expect(box.y < box.z)
    }

    @Test func eachCallIsAFreshCopy() {
        let models = CalibrationModels.shared
        #expect(models.beret() !== models.beret())
        #expect(models.bucket() !== models.bucket())
    }
}
