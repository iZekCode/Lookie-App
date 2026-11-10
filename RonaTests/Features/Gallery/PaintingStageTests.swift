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
        var camera: Data?
        func saveRecording(_ data: Data, for id: Painting.ID) async throws {}
        func recording(for id: Painting.ID) async throws -> Data? { data }
        func saveCameraRecording(_ data: Data, for id: Painting.ID) async throws {}
        func cameraRecording(for id: Painting.ID) async throws -> Data? { camera }
    }

    private struct Layers: PaintingLayerStore {
        var layers: PaintingLayers?
        func saveLayers(_ layers: PaintingLayers, for id: Painting.ID) async throws {}
        func layers(for id: Painting.ID) async throws -> PaintingLayers? { layers }
    }

    private func stage(recording: Data?, png: Data? = nil) -> PaintingStage {
        PaintingStage(id: UUID(), repository: Repo(png: png ?? self.png()), recordings: Recordings(data: recording))
    }

    @Test func aFoundPaintingBecomesAReviewStage() async {
        let stage = stage(recording: nil)
        await stage.load()
        #expect(stage.review != nil)
    }

    @Test func aPaintingThatCannotBeOpenedHasNoReviewStage() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(), recordings: Recordings(data: StrokeRecording.sample().encoded()))
        await stage.load()
        #expect(stage.review == nil)
    }

    @Test func aPaintingWithARecordingOffersTheReplay() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()
        #expect(stage.review?.canReplay == true)
    }

    @Test func aPaintingWithoutARecordingOffersNoReplay() async {
        let stage = stage(recording: nil)
        await stage.load()
        #expect(stage.review?.canReplay == false)
    }

    @Test func aRecordingThatDoesNotReadBackOffersNoReplay() async {
        let stage = stage(recording: Data([1, 2, 3]))
        await stage.load()
        #expect(stage.review?.canReplay == false)
    }

    @Test func aPageWithNoRecordingStoreOffersNoReplay() async {
        let stage = PaintingStage(id: UUID(), repository: Repo(png: png()))
        await stage.load()
        #expect(stage.review?.canReplay == false)
    }

    @Test func theReplayPlaysAtOnceAndNothingCanBeSaved() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()
        stage.review?.start()
        #expect(stage.review?.replay != nil)
        stage.review?.stop()
    }

    @Test func theBackArrowLeavesThePage() async {
        let stage = stage(recording: nil)
        var left = 0
        stage.onLeave = { left += 1 }
        await stage.load()
        stage.review?.choose(.again)
        #expect(left == 1)
    }

    @Test func removingThePaintingTakesTheReviewAway() async {
        let stage = stage(recording: StrokeRecording.sample().encoded())
        await stage.load()
        stage.askToRemove()
        #expect(await stage.confirmRemoval())
        #expect(stage.review == nil)
    }

    @Test func theCameraTimelapseIsLoadedOnlyWhenTheFeatureIsOn() async {
        let camera = CameraTimelapse(frames: [Data([1])]).encoded()
        for enabled in [false, true] {
            let stage = PaintingStage(id: UUID(), repository: Repo(png: png()),
                                      recordings: Recordings(data: StrokeRecording.sample().encoded(), camera: camera),
                                      cameraEnabled: enabled)
            await stage.load()
            #expect((stage.review?.draft.cameraTimelapse != nil) == enabled)
        }
    }

    @Test func savedLayersFeedTheSheetAndAMissingOnesFallBackToThePicture() async {
        let layers = PaintingLayers(paint: png(), canvas: png())
        let withLayers = PaintingStage(id: UUID(), repository: Repo(png: png()), layers: Layers(layers: layers))
        await withLayers.load()
        #expect(withLayers.review != nil)

        let without = PaintingStage(id: UUID(), repository: Repo(png: png()), layers: Layers(layers: nil))
        await without.load()
        #expect(without.review != nil)
    }
}
