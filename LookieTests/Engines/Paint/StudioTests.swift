//
//  StudioTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import RealityKit
import UIKit
import Testing
import simd
@testable import Lookie

@MainActor
struct StudioTests {
    @Test func theFabricPhotoCoversTheBoardWithoutStretching() {
        let wide = RealityEasel.fabric(boardAspect: 1.6).textureCoordinateTransform
        #expect(wide.scale.x == 1 && wide.scale.y < 1)
        #expect(abs(wide.offset.y - (1 - wide.scale.y) / 2) < 1e-5)
        let narrow = RealityEasel.fabric(boardAspect: 1.3).textureCoordinateTransform
        #expect(narrow.scale.x < 1 && narrow.scale.y == 1)
        #expect(abs(narrow.offset.x - (1 - narrow.scale.x) / 2) < 1e-5)
    }

    @Test func weaveTileMatchesThePaintShaderPitch() {
        let pitch = Studio.weaveTileSize / Float(Studio.threadsPerTile)
        #expect(abs(pitch - PaintSimulation.defaultWeaveThreadPitch) < 1e-6)
    }

    @Test func environmentLightIsDrawn() {
        #expect(Studio.environment() != nil)
    }
}
