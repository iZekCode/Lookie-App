//
//  GalleryStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct GalleryStageTests {
    private actor FakeGallery: GalleryRepository {
        var stored: [Painting]
        var deleted: [Painting.ID] = []
        var failDelete = false

        init(_ paintings: [Painting]) { stored = paintings }

        func paintings() async throws -> [Painting] { stored.filter { !$0.isDeleted } }
        func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
        func save(_ painting: Painting, png: Data) async throws {}
        func delete(id: Painting.ID) async throws {
            if failDelete { throw GalleryStoreError.notFound(id) }
            deleted.append(id)
            stored.removeAll { $0.id == id }
        }
        func makeDeleteFail() { failDelete = true }
    }

    private func painting(_ seconds: Double) -> Painting {
        Painting(paintedAt: Date(timeIntervalSince1970: seconds))
    }

    @Test func loadsNewestFirst() async {
        let old = painting(10), new = painting(20)
        let stage = GalleryStage(repository: FakeGallery([old, new]))

        await stage.load()

        #expect(stage.isLoaded)
        #expect(stage.paintings.map(\.id) == [new.id, old.id])
        #expect(stage.tiles.map(\.id) == [new.id, old.id])
    }

    @Test func groupsPaintingsByDayNewestFirst() async {
        let day: Double = 86_400
        let old = painting(10), new = painting(10 + 5 * day), newer = painting(10 + 5 * day + 60)
        let stage = GalleryStage(repository: FakeGallery([old, new, newer]))

        await stage.load()

        #expect(stage.days.map(\.tiles.count) == [2, 1])
        #expect(stage.days[0].tiles.map(\.id) == [newer.id, new.id])
        #expect(stage.days[1].tiles.map(\.id) == [old.id])
    }

    @Test func emptyGalleryStillCountsAsLoaded() async {
        let stage = GalleryStage(repository: FakeGallery([]))
        await stage.load()
        #expect(stage.isLoaded)
        #expect(stage.paintings.isEmpty)
    }

    @Test func askingDoesNotRemoveAnything() async {
        let a = painting(10)
        let gallery = FakeGallery([a])
        let stage = GalleryStage(repository: gallery)
        await stage.load()

        stage.ask(about: a.id)

        #expect(stage.asked?.id == a.id)
        #expect(stage.paintings.count == 1)
        #expect(await gallery.deleted.isEmpty)
    }

    @Test func cancellingKeepsThePainting() async {
        let a = painting(10)
        let gallery = FakeGallery([a])
        let stage = GalleryStage(repository: gallery)
        await stage.load()

        stage.ask(about: a.id)
        stage.cancelRemoval()
        await stage.confirmRemoval()

        #expect(stage.paintings.count == 1)
        #expect(await gallery.deleted.isEmpty)
    }

    @Test func confirmingMarksItDeletedAndHidesIt() async {
        let a = painting(10), b = painting(20)
        let gallery = FakeGallery([a, b])
        let stage = GalleryStage(repository: gallery)
        await stage.load()

        stage.ask(about: b.id)
        await stage.confirmRemoval()

        #expect(stage.paintings.map(\.id) == [a.id])
        #expect(await gallery.deleted == [b.id])
        #expect(!stage.removal.isAsking)
    }

    @Test func failedDeleteBringsThePaintingBack() async {
        let a = painting(10)
        let gallery = FakeGallery([a])
        await gallery.makeDeleteFail()
        let stage = GalleryStage(repository: gallery)
        await stage.load()

        stage.ask(about: a.id)
        await stage.confirmRemoval()

        #expect(stage.paintings.map(\.id) == [a.id])
    }
}
