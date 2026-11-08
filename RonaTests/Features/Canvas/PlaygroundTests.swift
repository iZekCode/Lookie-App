//
//  PlaygroundTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import Testing
import simd
@testable import Rona

@MainActor
struct PlaygroundTests {
    private let size = CGSize(width: 1600, height: 1000)
    private let frame: Float = 1.0 / 60

    private func playground(_ templateID: String? = nil) -> Playground {
        let playground = Playground(templateID: templateID, pixelsAcross: 256)
        playground.layout(size: size)
        return playground
    }

    private func uv(of world: SIMD3<Float>, in playground: Playground, atZ z: Float) -> SIMD2<Float> {
        let half = playground.easel.layout.visibleHalfSize(atZ: z)
        return SIMD2((world.x / half.x + 1) / 2, (1 - (world.y - CanvasLayout.cameraY) / half.y) / 2)
    }

    private func run(_ playground: Playground, seconds: Float) {
        for _ in 0..<Int(seconds / frame) { playground.step(dt: frame) }
    }

    @Test func fourCharactersSleepInARowAlongTheBottom() {
        let playground = playground()
        #expect(playground.perches.map(\.tool) == PaintTool.allCases)
        #expect(playground.perches.allSatisfy { $0.isAsleep })
        let slots = playground.easel.layout.characterSlots(count: 4)
        for (perch, slot) in zip(playground.perches, slots) {
            #expect(perch.root.simdPosition == SIMD3(slot.x, slot.y, CanvasLayout.characterZ))
        }
        let xs = playground.perches.map { $0.root.simdPosition.x }
        #expect(xs == xs.sorted())
    }

    @Test func theRowFollowsTheWindowShape() {
        let playground = playground()
        let before = playground.perches[0].root.simdPosition
        playground.layout(size: CGSize(width: 1000, height: 1000))
        #expect(playground.perches[0].root.simdPosition != before)
        let slots = playground.easel.layout.characterSlots(count: 4)
        #expect(playground.perches[3].root.simdPosition.x == slots[3].x)
    }

    @Test func aTemplateAddsItsOutlineAndNoTemplateAddsNone() {
        let plain = playground()
        let id = TemplateCatalog.authored[0].id
        let traced = playground(id)
        #expect(traced.scene.rootNode.childNodes.count == plain.scene.rootNode.childNodes.count + 1)
    }

    @Test func aTouchPaintsAndMakesADrawing() {
        let playground = playground()
        #expect(!playground.hasDrawing)
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 3)
        #expect(playground.hasDrawing)
    }

    @Test func nothingIsDrawnWithoutATouch() {
        let playground = playground()
        run(playground, seconds: 2)
        #expect(!playground.hasDrawing)
    }

    @Test func restartingTheCanvasClearsTheDrawing() {
        let playground = playground()
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 3)
        playground.pointer.lift()
        playground.restartCanvas()
        playground.step(dt: frame)
        #expect(!playground.hasDrawing)
    }

    @Test func rubbingTheLadybugOverASleepingCharacterWakesItAndTurnsTheBuddy() {
        let playground = playground()
        let target = playground.perches[1]
        let z = CanvasLayout.buddyZ(painting: true, brushSize: 1)
        playground.pointer.touch(at: uv(of: target.root.simdPosition, in: playground, atZ: z))
        run(playground, seconds: 6)
        #expect(playground.buddies[0].tool == target.tool)
        #expect(!target.isAsleep)
    }

    @Test func aFarAwayCharacterKeepsSleeping() {
        let playground = playground()
        playground.pointer.touch(at: SIMD2(0.5, 0.2))
        run(playground, seconds: 3)
        #expect(playground.perches.allSatisfy { $0.isAsleep })
    }

    @Test func leavingThePageDropsTheTouch() {
        let playground = playground()
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 1)
        playground.isAway = true
        #expect(!playground.pointer.isTouching)
    }
}
