//
//  PlaygroundTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import RealityKit
import Testing
import simd
@testable import Lookie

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

    @Test func fiveCharactersSleepInARowAlongTheBottom() {
        let playground = playground()
        #expect(playground.perches.map(\.tool) == PaintTool.allCases)
        #expect(playground.perches.allSatisfy { $0.isAsleep })
        let slots = playground.easel.layout.characterSlots(count: 5)
        for (perch, slot) in zip(playground.perches, slots) {
            #expect(perch.position == SIMD3(slot.x, slot.y, CanvasLayout.characterZ))
        }
        let xs = playground.perches.map { $0.position.x }
        #expect(xs == xs.sorted())
    }

    @Test func theRowFollowsTheWindowShape() {
        let playground = playground()
        let before = playground.perches[0].position
        playground.layout(size: CGSize(width: 1000, height: 1000))
        #expect(playground.perches[0].position != before)
        let slots = playground.easel.layout.characterSlots(count: 5)
        #expect(playground.perches[4].position.x == slots[4].x)
    }

    @Test func aTemplateGuideFollowsTheHandAcrossTheCanvasAndAFreeCanvasHasNone() {
        let plain = playground()
        #expect(plain.guideProgress == nil)
        let traced = playground(TemplateCatalog.authored[0].id)
        #expect(traced.guideProgress == 0)
        for k in 0..<300 {
            let t = Float(k) / 300
            traced.pointer.touch(at: SIMD2(0.1 + 0.8 * t, 0.5 + 0.3 * sin(t * 6)))
            traced.step(dt: frame)
        }
        #expect((traced.guideProgress ?? 0) > 0)
    }

    @Test func aTemplateAddsItsOutlineAndNoTemplateAddsNone() {
        let plain = playground()
        let id = TemplateCatalog.authored[0].id
        let traced = playground(id)
        #expect(traced.root.children.count == plain.root.children.count + 1)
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
        playground.pointer.liftAll()
        playground.restartCanvas()
        playground.step(dt: frame)
        #expect(!playground.hasDrawing)
    }

    @Test func rubbingTheLadybugOverASleepingCharacterWakesItAndTurnsTheBuddy() {
        let playground = playground()
        let target = playground.perches[1]
        let z = CanvasLayout.buddyZ(painting: true, brushSize: 1)
        playground.pointer.touch(at: uv(of: target.position, in: playground, atZ: z))
        run(playground, seconds: 6)
        #expect(playground.buddies[0].tool == target.tool)
        #expect(!target.isAsleep)
    }

    @Test func twoFingersPaintWithBothCharacters() {
        let playground = playground()
        playground.pointer.touch(id: 1, at: SIMD2(0.25, 0.4))
        playground.pointer.touch(id: 2, at: SIMD2(0.75, 0.4))
        run(playground, seconds: 3)
        let left = playground.buddies[0].toolPosition.x
        let right = playground.buddies[1].toolPosition.x
        #expect(left < right)
        #expect(playground.buddies.allSatisfy { $0.mode == .paint })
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

    private func cameraFrame(palm: SIMD2<Float>, fist: Bool) -> HandFrame {
        var joints = [SIMD2<Float>?](repeating: nil, count: HandJoint.allCases.count)
        joints[HandJoint.wrist.rawValue] = palm + SIMD2(0, 0.1)
        for (mcp, pip, tip, dx) in [(HandJoint.indexMCP, HandJoint.indexPIP, HandJoint.indexTip, Float(-0.03)),
                                    (.middleMCP, .middlePIP, .middleTip, 0.0),
                                    (.ringMCP, .ringPIP, .ringTip, 0.03),
                                    (.littleMCP, .littlePIP, .littleTip, 0.06)] {
            joints[mcp.rawValue] = palm + SIMD2(dx, -0.02)
            joints[pip.rawValue] = palm + SIMD2(dx, -0.1)
            joints[tip.rawValue] = palm + SIMD2(dx, fist ? -0.08 : -0.2)
        }
        return HandFrame(hands: [HandObservation(joints: joints, confidence: 1)], imageAspect: 0.75)
    }

    private func feedCamera(_ playground: Playground, fist: Bool, palm: SIMD2<Float>, seconds: Float) {
        for _ in 0..<Int(seconds / frame) {
            playground.ingest(cameraFrame(palm: palm, fist: fist))
            playground.step(dt: frame)
        }
    }

    @Test func aFistInTheCameraPaintsLikeATouch() {
        let playground = playground()
        feedCamera(playground, fist: true, palm: SIMD2(0.7, 0.45), seconds: 3)
        #expect(playground.hasDrawing)
    }

    @Test func anOpenHandMovesTheBuddyButDoesNotPaint() {
        let playground = playground()
        feedCamera(playground, fist: false, palm: SIMD2(0.7, 0.45), seconds: 3)
        #expect(!playground.hasDrawing)
    }

    @Test func handsAreIgnoredWhileAnotherPageIsUp() {
        let playground = playground()
        playground.isAway = true
        feedCamera(playground, fist: true, palm: SIMD2(0.7, 0.45), seconds: 3)
        #expect(!playground.hasDrawing)
    }

    private func body(raisedElbow: SIMD2<Float>) -> BodyFrame {
        var points = [BodyPoint?](repeating: nil, count: BodyJoint.allCases.count)
        func put(_ joint: BodyJoint, _ p: SIMD2<Float>) { points[joint.rawValue] = BodyPoint(location: p, confidence: 0.9) }
        put(.leftShoulder, SIMD2(0.4, 0.4))
        put(.rightShoulder, SIMD2(0.6, 0.4))
        put(.rightElbow, raisedElbow)
        put(.rightWrist, raisedElbow + (raisedElbow - SIMD2(0.6, 0.4)))
        return BodyFrame(points: points, imageAspect: 1)
    }

    @Test func aTouchOnlyPaintingHasNoMovementStats() {
        let playground = playground()
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 3)
        #expect(playground.sessionStats() == nil)
    }

    @Test func aFistPaintingRecordsTimeAndHeatmapForTheRightHand() throws {
        let playground = playground()
        feedCamera(playground, fist: true, palm: SIMD2(0.7, 0.45), seconds: 3)
        let stats = try #require(playground.sessionStats())
        #expect(stats.duration > 2.5)
        #expect((stats.pinchSeconds[.right] ?? 0) > 0.5)
        #expect(stats.pinchSeconds[.left] == nil)
        #expect(stats.heatmap.reduce(0) { $0 + Int($1) } > 50)
        #expect(stats.sideHeatmaps[.right]?.reduce(0) { $0 + Int($1) } == stats.heatmap.reduce(0) { $0 + Int($1) })
    }

    @Test func wipingInTheCameraCountsInTheMovementStats() throws {
        let playground = playground()
        for buddy in playground.buddies { _ = buddy.equip(.frog) }
        feedCamera(playground, fist: true, palm: SIMD2(0.7, 0.45), seconds: 3)
        let stats = try #require(playground.sessionStats())
        #expect((stats.pinchSeconds[.right] ?? 0) > 0.5)
        #expect(stats.heatmap.reduce(0) { $0 + Int($1) } > 50)
        #expect(stats.pathAccuracy == nil)
    }

    @Test func bodyFramesFillTheArmNumbers() throws {
        let playground = playground()
        for _ in 0..<20 {
            playground.ingest(body(raisedElbow: SIMD2(0.75, 0.4)))
            Thread.sleep(forTimeInterval: 0.01)
        }
        let stats = try #require(playground.sessionStats())
        #expect(stats.romDegrees[.right] != nil)
    }

    @Test func bodyFramesAreIgnoredWhileAnotherPageIsUp() {
        let playground = playground()
        playground.isAway = true
        for _ in 0..<20 { playground.ingest(body(raisedElbow: SIMD2(0.75, 0.4))) }
        #expect(playground.sessionStats() == nil)
    }

    @Test func savingAnEmptyCanvasGivesNoDraft() {
        #expect(playground().finishPainting() == nil)
    }

    @Test func savingAPaintingBuildsADraftWithTheTemplateAndDates() throws {
        let id = TemplateCatalog.authored[0].id
        let playground = playground(id)
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 3)
        let end = playground.startedAt.addingTimeInterval(60)
        let draft = try #require(playground.finishPainting(now: end))
        #expect(draft.templateID == id)
        #expect(draft.stats == nil)
        #expect(draft.startedAt == playground.startedAt)
        #expect(draft.endedAt == end)
        #expect(draft.photos.whole.width > 0)
        #expect(draft.painting.templateID == id)
    }

    @Test func aCameraPaintingCarriesItsMovementStatsIntoTheDraft() throws {
        let playground = playground()
        feedCamera(playground, fist: true, palm: SIMD2(0.7, 0.45), seconds: 3)
        let draft = try #require(playground.finishPainting())
        #expect(draft.stats?.sideHeatmaps[.right] != nil)
        #expect(draft.templateID == nil)
    }

    @Test func thePaintStaysOnTheEaselAfterSaving() throws {
        let playground = playground()
        playground.pointer.touch(at: SIMD2(0.5, 0.4))
        run(playground, seconds: 3)
        _ = try #require(playground.finishPainting())
        playground.step(dt: frame)
        #expect(playground.hasDrawing)
    }
}
