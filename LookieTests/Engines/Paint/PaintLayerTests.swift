//
//  PaintLayerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import Foundation
import Testing
import simd
@testable import Lookie

struct PaintLayerTests {
    private func layer() -> PaintLayer {
        PaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize, z: CanvasLayout.canvasZ,
                   pixelsAcross: 256)
    }

    @Test func setsUpOnThisDevice() {
        #expect(layer().isAvailable)
    }

    @Test func paintsClearsAndSettlesWithoutTrouble() {
        let paint = layer()
        paint.update(dt: 1.0 / 60)
        for tool in PaintTool.allCases {
            for dab in tool.dabs(from: SIMD2(0, 0), to: SIMD2(0.3, 0.1), radius: 0.1, speed: 1) {
                paint.stamp(from: dab.from, to: dab.to, radius: dab.radius, color: tool.color, speed: dab.speed,
                            seed: 0.5, style: dab.style, ncaModel: tool.colorIndex)
            }
        }
        for _ in 0..<30 { paint.update(dt: 1.0 / 60) }
        paint.clear()
        paint.update(dt: 1.0 / 60)
        #expect(paint.isAvailable)
    }

    @Test func undoGoesBackOneStrokeAtATimeWithNoLimit() async throws {
        let paint = layer()
        paint.update(dt: 1.0 / 60)
        var saved = 0
        for _ in 0..<12 {
            if paint.saveUndoPoint() { saved += 1 }
            paint.stamp(from: SIMD2(0, 0), to: SIMD2(0.3, 0.1), radius: 0.1, color: PaintTool.ladybug.color, speed: 1, seed: 0.5)
            paint.update(dt: 1.0 / 60)
            try await Task.sleep(for: .milliseconds(150))
        }
        #expect(saved > 3)
        #expect(paint.undoCount == saved)
        for _ in 0..<saved { #expect(paint.undo()) }
        #expect(paint.undoCount == 0)
        #expect(!paint.undo())
        for _ in 0..<200 {
            paint.update(dt: 1.0 / 60)
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(paint.isAvailable)
    }

    @Test func clearingForgetsTheUndoPoints() {
        let paint = layer()
        paint.update(dt: 1.0 / 60)
        paint.saveUndoPoint()
        paint.clear()
        #expect(paint.undoCount == 0)
    }

    @Test func bundleCarriesTheTextureModelAndShaders() {
        #expect(Bundle.main.url(forResource: "nca", withExtension: "bin") != nil)
        #expect(Bundle.main.url(forResource: "default", withExtension: "metallib") != nil)
    }
}
