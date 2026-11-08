//
//  PaintingStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import UIKit
import Testing
@testable import Rona

@MainActor
struct PaintingStageTests {
    private actor Repo: GalleryRepository {
        var png: Data?
        var failDelete = false
        private(set) var deleted: [Painting.ID] = []

        init(png: Data? = nil, failDelete: Bool = false) {
            self.png = png
            self.failDelete = failDelete
        }

        func paintings() async throws -> [Painting] { [] }
        func imageData(for id: Painting.ID) async throws -> Data {
            guard let png else { throw GalleryStoreError.notFound(id) }
            return png
        }
        func save(_ painting: Painting, png: Data) async throws {}
        func delete(id: Painting.ID) async throws {
            if failDelete { throw GalleryStoreError.notFound(id) }
            deleted.append(id)
        }
    }

    private func png() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30))
        return renderer.pngData { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        }
    }

    @Test func showsThePictureOnceLoaded() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(png: png()))
        await stage.load()
        #expect(stage.page.picture == .shown)
        #expect(stage.image != nil)
    }

    @Test func aMissingPictureBecomesMissingNotAnError() async {
        let stage = PaintingStage(id: UUID(), repository: Repo())
        await stage.load()
        #expect(stage.page.picture == .missing)
        #expect(stage.image == nil)
    }

    @Test func bytesThatAreNotAPictureCountAsMissing() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(png: Data([1, 2, 3])))
        await stage.load()
        #expect(stage.page.picture == .missing)
    }

    @Test func nothingIsRemovedBeforeYes() async {
        let id = UUID()
        let repo = Repo(png: png())
        let stage = PaintingStage(id: id, repository: repo)
        stage.askToRemove()
        stage.keep()
        #expect(await stage.confirmRemoval() == false)
        #expect(await repo.deleted.isEmpty)
    }

    @Test func yesMarksItDeletedAndLeaves() async {
        let id = UUID()
        let repo = Repo(png: png())
        let stage = PaintingStage(id: id, repository: repo)
        stage.askToRemove()
        #expect(await stage.confirmRemoval())
        #expect(await repo.deleted == [id])
    }

    @Test func aFailedRemovalStaysOnThePage() async {
        let repo = Repo(png: png(), failDelete: true)
        let stage = PaintingStage(id: UUID(), repository: repo)
        stage.askToRemove()
        #expect(await stage.confirmRemoval() == false)
        #expect(stage.page.removal == .failed)
    }

    private struct Recordings: PaintingRecordingStore {
        var data: Data?
        func saveRecording(_ data: Data, for id: Painting.ID) async throws {}
        func recording(for id: Painting.ID) async throws -> Data? { data }
        func saveCameraRecording(_ data: Data, for id: Painting.ID) async throws {}
        func cameraRecording(for id: Painting.ID) async throws -> Data? { nil }
    }

    private func stage(recording: Data?, png: Data? = nil) -> PaintingStage {
        PaintingStage(id: UUID(), repository: Repo(png: png ?? self.png()), recordings: Recordings(data: recording),
                      makeAudio: { nil })
    }

    @Test func aPaintingWithARecordingOffersTheReplay() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()
        #expect(stage.canReplay)
    }

    @Test func aPaintingWithoutARecordingOffersNoReplay() async {
        let stage = stage(recording: nil)
        await stage.load()
        #expect(!stage.canReplay)
    }

    @Test func aRecordingThatDoesNotReadBackOffersNoReplay() async {
        let stage = stage(recording: Data([1, 2, 3]))
        await stage.load()
        #expect(!stage.canReplay)
    }

    @Test func aPageWithNoRecordingStoreOffersNoReplay() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(png: png()))
        await stage.load()
        #expect(!stage.canReplay)
    }

    @Test func aPaintingThatCannotBeOpenedOffersNoReplay() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(), recordings: Recordings(data: StrokeRecording.sample().encoded()))
        await stage.load()
        #expect(!stage.canReplay)
    }

    @Test func theReplayStartsOnceAndGoesAwayWhenItEnds() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()

        stage.startReplay()
        let first = stage.replay
        stage.startReplay()

        #expect(first != nil)
        #expect(stage.replay === first)
        #expect(!stage.canReplay)
        stage.replay?.finish()
        #expect(stage.replay == nil)
        #expect(stage.canReplay)
    }

    @Test func removingThePaintingTakesTheReplayAway() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()
        stage.askToRemove()
        #expect(await stage.confirmRemoval())
        #expect(!stage.canReplay)
    }

    private struct CameraRecordings: PaintingRecordingStore {
        func saveRecording(_ data: Data, for id: Painting.ID) async throws {}
        func recording(for id: Painting.ID) async throws -> Data? { StrokeRecording.sample().encoded() }
        func saveCameraRecording(_ data: Data, for id: Painting.ID) async throws {}
        func cameraRecording(for id: Painting.ID) async throws -> Data? { CameraTimelapse(frames: [Data([1])]).encoded() }
    }

    @Test func theCameraTimelapseIsLoadedOnlyWhenTheFeatureIsOn() async {
        for enabled in [false, true] {
            let stage = PaintingStage(id: UUID(), repository: Repo(png: png()), recordings: CameraRecordings(),
                                      makeAudio: { nil }, cameraEnabled: enabled)
            await stage.load()
            #expect((stage.camera != nil) == enabled)
            stage.startReplay()
            #expect((stage.replay?.camera != nil) == enabled)
        }
    }
}
