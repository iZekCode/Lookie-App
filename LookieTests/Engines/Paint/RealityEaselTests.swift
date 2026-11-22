//
//  RealityEaselTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import CoreGraphics
import RealityKit
import Testing
import simd
@testable import Lookie

@MainActor
struct RealityEaselTests {
    @Test func fittingMovesTheCameraBackForAWiderOrTallerWindow() {
        let easel = RealityEasel(paint: Entity())
        let before = easel.camera.position.z
        easel.fit(size: CGSize(width: 1000, height: 1000))
        #expect(easel.camera.position.z != before)
        #expect(easel.camera.position == SIMD3(0, CanvasLayout.cameraY, easel.layout.cameraDistance))
    }

    @Test func shakingKeepsTheCameraNearRest() {
        let easel = RealityEasel(paint: Entity())
        easel.shakeCamera(0.05)
        let p = easel.camera.position
        #expect(abs(p.x) <= 0.05 && abs(p.y - CanvasLayout.cameraY) <= 0.05)
        easel.shakeCamera(0)
        #expect(easel.camera.position == SIMD3(0, CanvasLayout.cameraY, easel.layout.cameraDistance))
    }

    @Test func thePaintLiesJustInFrontOfTheFabric() {
        let paint = Entity()
        paint.position.z = CanvasLayout.canvasZ + 0.0015
        let easel = RealityEasel(paint: paint)
        #expect(paint.parent === easel.root)
        let board = easel.root.children.first { $0.components.has(ModelComponent.self) }
        #expect(board?.position.z == CanvasLayout.canvasZ)
    }

    @Test func theBoardStepsAsideAndComesBack() {
        let easel = RealityEasel(paint: Entity())
        easel.setBoardVisible(false)
        #expect(!easel.isBoardVisible)
        easel.setBoardVisible(true)
        #expect(easel.isBoardVisible)
    }
}
