//
//  RealityPaintLayerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import Testing
@testable import Lookie

@MainActor
struct RealityPaintLayerTests {
    @Test func showsThePaintOnAPlaneOfItsSize() throws {
        let layer = RealityPaintLayer(center: SIMD2(0.1, 0.2), size: SIMD2(1.5, 1), z: -0.1, pixelsAcross: 256)
        #expect(layer.isAvailable)
        #expect(layer.entity.position == SIMD3(0.1, 0.2, -0.1))
        let bounds = try #require(layer.entity.model).mesh.bounds
        #expect(abs(bounds.extents.x - 1.5) < 0.001 && abs(bounds.extents.y - 1) < 0.001)
    }

    @Test func paintsClearsAndKeepsGoing() {
        let layer = RealityPaintLayer(center: .zero, size: SIMD2(1, 1), z: 0, pixelsAcross: 128)
        layer.stamp(from: .zero, to: SIMD2(0.2, 0), radius: 0.05, color: PaintTool.ladybug.color, speed: 1, seed: 1)
        layer.update(dt: 1.0 / 60)
        layer.erase(at: .zero, radius: 0.1, dt: 0.1)
        layer.recolor(at: .zero, radius: 0.1, color: PaintTool.bee.color)
        layer.update(dt: 1.0 / 60)
        layer.clear()
        layer.update(dt: 1.0 / 60)
        #expect(layer.isAvailable)
        #expect(layer.simulation.undoCount == 0)
    }
}
