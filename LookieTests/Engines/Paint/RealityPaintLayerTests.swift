//
//  RealityPaintLayerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Metal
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

    private func canvas() -> RealityPaintLayer {
        RealityPaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize, z: CanvasLayout.canvasZ,
                          pixelsAcross: 256)
    }

    // Only two undo copies are written at a time, so on a busy Mac the next one has to wait for its turn.
    private func saveUndoPoint(on paint: RealityPaintLayer) async throws -> Bool {
        for _ in 0..<3000 {
            if paint.saveUndoPoint() { return true }
            try await Task.sleep(for: .milliseconds(10))
        }
        return false
    }

    @Test func undoGoesBackOneStrokeAtATimeWithNoLimit() async throws {
        let paint = canvas()
        paint.update(dt: 1.0 / 60)
        let strokes = 12
        for _ in 0..<strokes {
            try #require(await saveUndoPoint(on: paint))
            paint.stamp(from: SIMD2(0, 0), to: SIMD2(0.3, 0.1), radius: 0.1, color: PaintTool.ladybug.color, speed: 1, seed: 0.5)
            paint.update(dt: 1.0 / 60)
        }
        #expect(paint.undoCount == strokes)
        for _ in 0..<strokes { #expect(paint.undo()) }
        #expect(paint.undoCount == 0)
        #expect(!paint.undo())
        for _ in 0..<200 {
            paint.update(dt: 1.0 / 60)
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(paint.isAvailable)
    }

    @Test func clearingForgetsTheUndoPoints() {
        let paint = canvas()
        paint.update(dt: 1.0 / 60)
        paint.saveUndoPoint()
        paint.clear()
        #expect(paint.undoCount == 0)
    }

    @Test func overTheCameraItKeepsTheCanvasLook() {
        let paint = canvas()
        paint.setOverCamera(true)
        #expect(paint.look == .canvas)
        #expect(paint.simulation.overCamera)
        _ = paint.withStudioLook { paint.look }
        #expect(paint.simulation.overCamera)
        paint.setOverCamera(false)
        #expect(!paint.simulation.overCamera)
        #expect(paint.look == .canvas)
    }

    @Test func bundleCarriesTheShaders() {
        let library = MTLCreateSystemDefaultDevice()?.makeDefaultLibrary()
        for name in ["paintStep", "paintShade", "paintLook"] {
            #expect(library?.makeFunction(name: name) != nil)
        }
    }
}
