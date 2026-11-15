//
//  StudioTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import SceneKit
import UIKit
import Testing
import simd
@testable import Lookie

struct StudioTests {
    @Test func theFabricPhotoCoversTheBoardWithoutStretching() {
        let wide = Studio.canvasMaterial(boardAspect: 1.6)
        #expect(wide.diffuse.contents is UIImage)
        let w = wide.diffuse.contentsTransform
        #expect(w.m11 == 1 && w.m22 < 1)
        #expect(abs(w.m42 - (1 - w.m22) / 2) < 1e-5)

        let narrow = Studio.canvasMaterial(boardAspect: 1.3).diffuse.contentsTransform
        #expect(narrow.m11 < 1 && narrow.m22 == 1)
        #expect(abs(narrow.m41 - (1 - narrow.m11) / 2) < 1e-5)
    }

    @Test func weaveTileMatchesThePaintShaderPitch() {
        let pitch = Studio.weaveTileSize / Float(Studio.threadsPerTile)
        #expect(abs(pitch - PaintLayer.defaultWeaveThreadPitch) < 1e-6)
    }

    @Test func environmentLightIsDrawn() {
        #expect(Studio.environment() != nil)
    }
}
