//
//  ReviewSaverTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Rona

struct ReviewSaverTests {
    private func makeStore() -> (LocalGalleryStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "rona-review-\(UUID().uuidString)", directoryHint: .isDirectory)
        return (LocalGalleryStore(folder: folder), folder)
    }

    private actor Counter {
        private(set) var value = 0
        func bump() { value += 1 }
    }

    private struct BrokenGallery: GalleryRepository {
        struct Failure: Error {}
        func paintings() async throws -> [Painting] { [] }
        func imageData(for id: Painting.ID) async throws -> Data { throw Failure() }
        func save(_ painting: Painting, png: Data) async throws { throw Failure() }
        func delete(id: Painting.ID) async throws {}
    }

    @Test func aSavedDraftShowsUpWithItsPictureStatsAndLayers() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var draft = ReviewDraft.sample(templateID: "cat")
        draft.stats?.maxTrunkLean = 12
        let saver = ReviewSaver(gallery: store, stats: store, layers: store)

        let painting = try await saver.save(draft)

        #expect(painting == draft.painting)
        #expect(try await store.paintings() == [draft.painting])
        #expect(try await store.imageData(for: draft.id).prefix(4) == Data([0x89, 0x50, 0x4E, 0x47]))
        #expect(try await store.stats(for: draft.id)?.maxTrunkLean == 12)
        let layers = try await store.layers(for: draft.id)
        #expect(layers?.paint.isEmpty == false && layers?.canvas.isEmpty == false)
    }

    @Test func aPaintingMadeByTouchSavesWithoutStats() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var draft = ReviewDraft.sample()
        draft.stats = nil

        try await ReviewSaver(gallery: store, stats: store, layers: store).save(draft)

        #expect(try await store.paintings().count == 1)
        #expect(try await store.stats(for: draft.id) == nil)
    }

    @Test func theBackupIsToldOnlyAfterTheSave() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let draft = ReviewDraft.sample()
        let told = Counter()
        let saver = ReviewSaver(gallery: store, stats: store, layers: store, afterSave: {
            let saved = (try? await store.paintings().count) ?? 0
            if saved == 1 { await told.bump() }
        })

        try await saver.save(draft)

        #expect(await told.value == 1)
    }

    @Test func aFailedSaveThrowsAndDoesNotTellTheBackup() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let told = Counter()
        let saver = ReviewSaver(gallery: BrokenGallery(), stats: store, layers: store, afterSave: { await told.bump() })

        await #expect(throws: BrokenGallery.Failure.self) { try await saver.save(ReviewDraft.sample()) }
        #expect(await told.value == 0)
    }

    @Test func aPictureThatCannotBeEncodedIsNotSaved() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var saver = ReviewSaver(gallery: store, stats: store, layers: store)
        saver.encode = { _ in nil }

        await #expect(throws: ReviewSaver.SaveError.imageEncoding) { try await saver.save(ReviewDraft.sample()) }
        #expect(try await store.paintings().isEmpty)
    }

    @Test func savingTheSameDraftTwiceKeepsOnePainting() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let draft = ReviewDraft.sample()
        let saver = ReviewSaver(gallery: store, stats: store, layers: store)

        try await saver.save(draft)
        try await saver.save(draft)

        #expect(try await store.paintings().count == 1)
    }

    @Test func missingLayersDoNotStopTheSave() async throws {
        struct NoLayers: PaintingLayerStore {
            struct Failure: Error {}
            func saveLayers(_ layers: PaintingLayers, for id: Painting.ID) async throws { throw Failure() }
            func layers(for id: Painting.ID) async throws -> PaintingLayers? { nil }
        }
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }

        try await ReviewSaver(gallery: store, stats: store, layers: NoLayers()).save(ReviewDraft.sample())

        #expect(try await store.paintings().count == 1)
    }

    @Test func aRecordingIsKeptNextToThePainting() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var draft = ReviewDraft.sample()
        draft.recording = .sample()

        let painting = try await ReviewSaver(gallery: store, stats: store, layers: store, recordings: store).save(draft)

        #expect(painting.hasRecording)
        let data = try #require(try await store.recording(for: draft.id))
        #expect(StrokeRecording(data: data) == draft.recording)
    }

    @Test func aDraftWithoutARecordingLeavesNoFile() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let draft = ReviewDraft.sample()

        let painting = try await ReviewSaver(gallery: store, stats: store, layers: store, recordings: store).save(draft)

        #expect(!painting.hasRecording)
        #expect(try await store.recording(for: draft.id) == nil)
    }

    @Test func aRecordingThatCannotBeWrittenDoesNotStopTheSave() async throws {
        struct NoRecordings: PaintingRecordingStore {
            struct Failure: Error {}
            func saveRecording(_ data: Data, for id: Painting.ID) async throws { throw Failure() }
            func recording(for id: Painting.ID) async throws -> Data? { nil }
            func saveCameraRecording(_ data: Data, for id: Painting.ID) async throws { throw Failure() }
            func cameraRecording(for id: Painting.ID) async throws -> Data? { nil }
        }
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var draft = ReviewDraft.sample()
        draft.recording = .sample()

        try await ReviewSaver(gallery: store, stats: store, layers: store, recordings: NoRecordings()).save(draft)

        #expect(try await store.paintings().count == 1)
    }

    @Test func theCameraTimelapseIsKeptOnlyWhenTheFeatureIsOn() async throws {
        for enabled in [false, true] {
            let (store, folder) = makeStore()
            defer { try? FileManager.default.removeItem(at: folder) }
            var draft = ReviewDraft.sample()
            draft.cameraTimelapse = CameraTimelapse(frames: [Data([1, 2, 3])])
            let saver = ReviewSaver(gallery: store, stats: store, layers: store, recordings: store,
                                    keepsCameraTimelapse: enabled)

            try await saver.save(draft)

            let kept = try await store.cameraRecording(for: draft.id)
            #expect((kept != nil) == enabled)
            if enabled { #expect(kept.flatMap { CameraTimelapse(data: $0) } == draft.cameraTimelapse) }
        }
    }

    @Test func theSavedFeatureSettingKeepsTheCameraFile() async throws {
        let (store, folder) = makeStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        var draft = ReviewDraft.sample()
        draft.cameraTimelapse = CameraTimelapse(frames: [Data([1])])

        try await ReviewSaver(gallery: store, stats: store, layers: store, recordings: store).save(draft)

        #expect(try await store.cameraRecording(for: draft.id) != nil)
    }
}
