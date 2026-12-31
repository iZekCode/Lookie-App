//
//  PlaygroundFrogTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import CoreGraphics
import Foundation
import Testing
import simd
@testable import Lookie

@MainActor
struct PlaygroundFrogTests {
    private let frame: Float = 1.0 / 60
    private let folder: URL
    private let files: CanvasDraftFiles

    init() {
        folder = FileManager.default.temporaryDirectory.appending(path: "PlaygroundFrog-\(UUID().uuidString)", directoryHint: .isDirectory)
        files = CanvasDraftFiles(folder: folder, pixelsAcross: 256)
    }

    private func playground(_ templateID: String? = nil, drafts: CanvasDraftShelf? = nil, resuming opened: OpenedCanvasDraft? = nil) -> Playground {
        let playground = Playground(templateID: templateID, pixelsAcross: 256, drafts: drafts, resuming: opened)
        playground.layout(size: CGSize(width: 1600, height: 1000))
        return playground
    }

    private func give(_ tool: PaintTool, to playground: Playground) {
        for buddy in playground.buddies { _ = buddy.equip(tool) }
    }

    // Moves one finger along a line there and back; the GPU gets a moment every frame so its map of the paint arrives.
    private func rub(_ playground: Playground, passes: Int, from a: SIMD2<Float> = SIMD2(0.2, 0.4), to b: SIMD2<Float> = SIMD2(0.8, 0.4),
                     framesEach: Int = 50) async throws {
        for pass in 0..<passes {
            for k in 0...framesEach {
                let t = Float(k) / Float(framesEach)
                playground.pointer.touch(at: a + (b - a) * (pass % 2 == 0 ? t : 1 - t))
                playground.step(dt: frame)
                try await Task.sleep(for: .milliseconds(3))
            }
        }
        playground.pointer.liftAll()
        for _ in 0..<5 {
            playground.step(dt: frame)
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    // One long rub with a big frog over the whole middle of the canvas, going there and back on every row.
    private func wipeEverything(_ playground: Playground) async throws {
        playground.settings.characterSize = CanvasLayout.brushSizeRange.upperBound
        for row in stride(from: Float(0.3), through: 0.8, by: 0.1) {
            for k in 0..<120 {
                let t = 1 - abs(Float(k % 60) / 30 - 1)
                playground.pointer.touch(at: SIMD2(0.2 + 0.6 * t, row))
                playground.step(dt: frame)
                try await Task.sleep(for: .milliseconds(2))
            }
        }
        playground.pointer.liftAll()
        for _ in 0..<5 {
            playground.step(dt: frame)
            try await Task.sleep(for: .milliseconds(10))
        }
        playground.settings.characterSize = 1
    }

    private func paintALine(_ playground: Playground) async throws {
        try await rub(playground, passes: 1, from: SIMD2(0.4, 0.4), to: SIMD2(0.6, 0.4))
        #expect(playground.hasDrawing && playground.canUndo)
    }

    private func undoCount(_ playground: Playground) -> Int {
        var count = 0
        while playground.canUndo {
            playground.undoStroke()
            count += 1
        }
        return count
    }

    private func wait(at place: SourceLocation = #_sourceLocation, for condition: () -> Bool) async throws {
        for _ in 0..<500 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition(), sourceLocation: place)
    }

    @Test func rubbingAnEmptyCanvasLeavesNothingToTakeBack() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let playground = playground(drafts: drafts)
        give(.frog, to: playground)
        try await rub(playground, passes: 3)
        playground.saveDraft()
        try await Task.sleep(for: .milliseconds(200))
        #expect(!playground.canUndo && !playground.hasDrawing && !drafts.hasDraft)
        #expect(playground.finishPainting() == nil)
    }

    @Test func aLightRubKeepsThePaintingAndIsOneUndoStep() async throws {
        let playground = playground()
        try await paintALine(playground)
        give(.frog, to: playground)
        try await rub(playground, passes: 1, from: SIMD2(0.5, 0.2), to: SIMD2(0.5, 0.6))
        #expect(playground.hasDrawing)
        #expect(undoCount(playground) == 2)
    }

    private func pixels(_ playground: Playground) throws -> [UInt8] {
        let image = try #require(playground.finishPainting()).photos.whole
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                                bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }

    private func difference(_ a: [UInt8], _ b: [UInt8]) -> Double {
        Double(zip(a, b).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(a.count)
    }

    @Test func undoPutsTheWipedPaintBackAsItWas() async throws {
        let playground = playground()
        try await paintALine(playground)
        for _ in 0..<360 { playground.step(dt: frame) }
        let before = try pixels(playground)
        give(.frog, to: playground)
        try await rub(playground, passes: 3, from: SIMD2(0.5, 0.2), to: SIMD2(0.5, 0.6))
        let wiped = try difference(before, pixels(playground))
        playground.undoStroke()
        var back = wiped
        let start = ContinuousClock.now
        while back > wiped * 0.2, start.duration(to: .now) < .seconds(60) {
            playground.step(dt: frame)
            try await Task.sleep(for: .milliseconds(20))
            back = try difference(before, pixels(playground))
        }
        #expect(wiped > 0.1)
        #expect(back <= wiped * 0.2)
    }

    @Test func aTapWithTheFrogAddsNoUndoStep() async throws {
        let playground = playground()
        try await paintALine(playground)
        give(.frog, to: playground)
        try await rub(playground, passes: 1, from: SIMD2(0.5, 0.4), to: SIMD2(0.5, 0.4), framesEach: 6)
        #expect(undoCount(playground) == 1)
    }

    @Test func wipingEverythingDropsTheDraftAndUndoBringsItBack() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let playground = playground(drafts: drafts)
        try await paintALine(playground)
        playground.saveDraft()
        try await wait { drafts.hasDraft }
        give(.frog, to: playground)
        try await wipeEverything(playground)
        #expect(!playground.hasDrawing && !drafts.hasDraft)
        #expect(playground.finishPainting() == nil)
        playground.saveDraft()
        try await Task.sleep(for: .milliseconds(200))
        #expect(await !files.check())

        playground.undoStroke()
        #expect(playground.hasDrawing)
        let start = ContinuousClock.now
        while !drafts.hasDraft, start.duration(to: .now) < .seconds(60) {
            playground.step(dt: frame)
            try await Task.sleep(for: .milliseconds(3))
        }
        #expect(playground.hasDrawing && drafts.hasDraft)
        #expect(playground.finishPainting() != nil)
    }

    @Test func aPaintingGoneOnWithCanBeWipedAndPaintedAgain() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let before = playground(drafts: drafts)
        try await paintALine(before)
        before.saveDraft()
        try await wait { drafts.hasDraft }
        let opened = try #require(await drafts.open())
        let after = playground(drafts: drafts, resuming: opened)
        after.step(dt: frame)
        give(.frog, to: after)
        try await rub(after, passes: 1, from: SIMD2(0.5, 0.2), to: SIMD2(0.5, 0.6))
        #expect(after.hasDrawing && after.canUndo)
        try await wipeEverything(after)
        #expect(!after.hasDrawing && !drafts.hasDraft)
        give(.bee, to: after)
        try await paintALine(after)
    }

    @Test func wipingNeverTouchesTheDotsOrTheScore() async throws {
        let playground = playground(TemplateCatalog.authored[0].id)
        give(.frog, to: playground)
        for row in [Float(0.2), 0.35, 0.5, 0.65] {
            try await rub(playground, passes: 1, from: SIMD2(0.1, row), to: SIMD2(0.9, row))
        }
        #expect(playground.guideProgress == 0)
        give(.ladybug, to: playground)
        for row in [Float(0.3), 0.4, 0.5, 0.6] {
            try await rub(playground, passes: 1, from: SIMD2(0.1, row), to: SIMD2(0.9, row))
        }
        let traced = try #require(playground.guideProgress)
        #expect(traced > 0)
        give(.frog, to: playground)
        for row in [Float(0.3), 0.4, 0.5, 0.6] {
            try await rub(playground, passes: 3, from: SIMD2(0.1, row), to: SIMD2(0.9, row))
        }
        #expect(playground.guideProgress == traced)
        #expect(!playground.celebrationIsDue)
    }

    @Test func oneHandPaintsWhileTheOtherWipes() async throws {
        let playground = playground()
        _ = playground.buddies[1].equip(.frog)
        for k in 0..<120 {
            let t = Float(k) / 120
            playground.pointer.touch(id: 1, at: SIMD2(0.2 + 0.2 * t, 0.3))
            playground.pointer.touch(id: 2, at: SIMD2(0.8 - 0.2 * t, 0.5))
            playground.step(dt: frame)
            try await Task.sleep(for: .milliseconds(2))
        }
        #expect(playground.buddies.map(\.tool) == [.ladybug, .frog])
        #expect(playground.buddies.allSatisfy { $0.mode == .paint })
        #expect(playground.hasDrawing)
        #expect(undoCount(playground) == 1)
    }

    @Test func theFrogFliesInTheCelebration() {
        let playground = playground()
        playground.isCelebrating = true
        playground.step(dt: frame)
        #expect(playground.parade?.tools.filter { $0 == .frog }.count == 1)
    }
}
