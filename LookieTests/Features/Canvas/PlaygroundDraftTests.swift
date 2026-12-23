//
//  PlaygroundDraftTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import CoreGraphics
import Foundation
import Testing
import simd
@testable import Lookie

@MainActor
struct PlaygroundDraftTests {
    private let frame: Float = 1.0 / 60
    private let template = TemplateCatalog.authored[0].id
    private let folder: URL
    private let files: CanvasDraftFiles

    init() {
        folder = FileManager.default.temporaryDirectory.appending(path: "PlaygroundDraft-\(UUID().uuidString)", directoryHint: .isDirectory)
        files = CanvasDraftFiles(folder: folder, pixelsAcross: 256)
    }

    private func playground(_ drafts: CanvasDraftShelf?, resuming opened: OpenedCanvasDraft? = nil,
                            settings: SettingsStore? = nil) -> Playground {
        let playground = Playground(templateID: template, settings: settings, pixelsAcross: 256, drafts: drafts, resuming: opened)
        playground.layout(size: CGSize(width: 1600, height: 1000))
        return playground
    }

    private func paint(_ playground: Playground, seconds: Float = 3) {
        for k in 0..<Int(seconds / frame) {
            playground.pointer.touch(at: SIMD2(0.3 + 0.4 * Float(k) * frame / seconds, 0.4))
            playground.step(dt: frame)
        }
        playground.pointer.liftAll()
        playground.step(dt: frame)
    }

    private func wait(for condition: () -> Bool) async throws {
        for _ in 0..<500 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }

    private func pixels(_ image: CGImage) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                                bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }

    @Test func paintingIsSavedByItselfAndAnEmptyCanvasIsNot() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let playground = playground(drafts)
        for _ in 0..<400 { playground.step(dt: frame) }
        playground.saveDraft()
        try await Task.sleep(for: .milliseconds(200))
        #expect(!drafts.hasDraft)
        paint(playground, seconds: 6)
        try await wait { drafts.hasDraft }
    }

    @Test func thePaintingGoesOnAfterTheAppWasClosed() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let before = playground(drafts)
        before.settings.characterSize = 1.2
        before.cameraMode = .off
        paint(before)
        let picture = try #require(before.finishPainting())
        before.saveDraft()
        try await wait { drafts.hasDraft }

        let reopened = CanvasDraftShelf(files: CanvasDraftFiles(folder: folder, pixelsAcross: 256))
        await reopened.load()
        #expect(reopened.hasDraft)
        let opened = await reopened.open()
        let newer = SettingsStore.temporary()
        newer.values.sensitivity = 2.5
        let after = playground(reopened, resuming: try #require(opened), settings: newer)
        #expect(after.hasDrawing)
        #expect(!after.canUndo)
        #expect(after.draftID == before.draftID)
        #expect(after.startedAt == before.startedAt)
        #expect(after.guideProgress == before.guideProgress)
        #expect(after.settings == newer.values)
        #expect(after.settings.characterSize == 1)
        #expect(after.cameraMode == .off)
        #expect(after.buddies.map(\.tool) == before.buddies.map(\.tool))
        let again = try #require(after.finishPainting())
        #expect(again.templateID == template)
        let a = pixels(picture.photos.whole), b = pixels(again.photos.whole)
        #expect(a.count == b.count)
        let off = zip(a, b).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
        #expect(Double(off) / Double(a.count) < 0.5)
        paint(after)
        #expect(after.canUndo)
    }

    @Test func clearingTheCanvasThrowsTheDraftAway() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let playground = playground(drafts)
        paint(playground)
        playground.saveDraft()
        try await wait { drafts.hasDraft }
        playground.restartCanvas()
        #expect(!drafts.hasDraft)
        paint(playground)
        playground.saveDraft()
        try await wait { drafts.hasDraft }
    }

    @Test func aDroppedDraftDoesNotComeBack() async throws {
        let drafts = CanvasDraftShelf(files: files)
        let playground = playground(drafts)
        paint(playground)
        playground.saveDraft()
        playground.dropDraft()
        paint(playground, seconds: 6)
        playground.saveDraft()
        try await Task.sleep(for: .milliseconds(800))
        #expect(!drafts.hasDraft)
        #expect(await !files.check())
    }

    @Test func aDeletedGalleryCopyGetsANewID() {
        let id = UUID()
        let live = Painting(id: id, paintedAt: Date())
        let deleted = Painting(id: id, paintedAt: Date(), deletedAt: Date())
        #expect(CanvasDraft.freshID(id, saved: []) == id)
        #expect(CanvasDraft.freshID(id, saved: [live]) == id)
        #expect(CanvasDraft.freshID(id, saved: [deleted]) != id)
    }
}
