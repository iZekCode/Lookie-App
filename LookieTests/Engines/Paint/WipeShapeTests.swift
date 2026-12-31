//
//  WipeShapeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import Testing
import simd
@testable import Lookie

struct WipeShapeTests {
    private var layout: CanvasLayout {
        var layout = CanvasLayout()
        layout.fit(width: 1600, height: 1000)
        return layout
    }

    @Test func theWipeGrowsWithTheBrushSize() {
        let sizes: [Float] = [CanvasLayout.brushSizeRange.lowerBound, 1, CanvasLayout.brushSizeRange.upperBound]
        let radii = sizes.map { WipeShape.spot(at: SIMD3(0, 0, CanvasLayout.canvasZ), bodyScale: 0.2 * $0, layout: layout).radius }
        for (size, radius) in zip(sizes, radii) {
            #expect(abs(radius - radii[1] * size) < 1e-4)
            #expect(abs(radius * 2 - WipeShape.bodyWidth * 0.2 * size) < 1e-4)
        }
    }

    @Test func theWipeLiesUnderTheBodyAsTheChildSeesIt() {
        let uv = SIMD2<Float>(0.92, 0.15)
        let height = WipeShape.height(bodyScale: 0.5)
        let spot = WipeShape.spot(at: layout.worldPoint(uv, z: height), bodyScale: 0.5, layout: layout)
        let seen = layout.worldPoint(uv, z: CanvasLayout.canvasZ)
        #expect(simd_distance(spot.point, SIMD2(seen.x, seen.y)) < 1e-4)
    }

    @Test func aBiggerFrogStandsFurtherFromTheCanvas() {
        #expect(WipeShape.height(bodyScale: 0.1) > CanvasLayout.canvasZ)
        #expect(WipeShape.height(bodyScale: 0.5) > WipeShape.height(bodyScale: 0.1))
    }
}
