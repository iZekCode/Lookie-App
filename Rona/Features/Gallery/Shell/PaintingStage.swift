//
//  PaintingStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import UIKit

// Drives the one-painting page: loads the picture, its layers and its replay from the iPad into the review-style stage, and removes it only after the child says yes.
@Observable
final class PaintingStage {
    private(set) var page: PaintingPage
    private(set) var image: UIImage?
    private(set) var review: ReviewStage?

    @ObservationIgnored var onLeave: (() -> Void)?

    @ObservationIgnored private let repository: any GalleryRepository
    @ObservationIgnored private let layers: (any PaintingLayerStore)?
    @ObservationIgnored private let recordings: (any PaintingRecordingStore)?
    @ObservationIgnored private let audio: GrooveEngine?
    @ObservationIgnored private let cameraEnabled: Bool
    @ObservationIgnored private let thumbnails: GalleryThumbnails

    init(id: Painting.ID, repository: any GalleryRepository, layers: (any PaintingLayerStore)? = nil,
         recordings: (any PaintingRecordingStore)? = nil, audio: GrooveEngine? = nil,
         cameraEnabled: Bool = CameraTimelapse.isEnabled) {
        page = PaintingPage(id: id)
        self.repository = repository
        self.layers = layers
        self.recordings = recordings
        self.audio = audio
        self.cameraEnabled = cameraEnabled
        thumbnails = GalleryThumbnails(repository: repository)
    }

    func load() async {
        image = await thumbnails.image(for: page.id, maxPixels: GalleryThumbnails.fullPixels)
        page.pictureLoaded(found: image != nil)
        guard let cgImage = image?.cgImage else { return }
        let id = page.id
        let layerData = (try? await layers?.layers(for: id)) ?? nil
        let recordingData = (try? await recordings?.recording(for: id)) ?? nil
        let cameraData = cameraEnabled ? ((try? await recordings?.cameraRecording(for: id)) ?? nil) : nil
        let draft = await Task.detached {
            ReviewDraft.opened(whole: cgImage, layers: layerData, recording: recordingData.flatMap { StrokeRecording(data: $0) },
                               cameraTimelapse: cameraData.flatMap { CameraTimelapse(data: $0) })
        }.value
        let stage = ReviewStage(draft: draft, saver: nil, audio: audio)
        stage.onFinish = { [weak self] _ in self?.onLeave?() }
        review = stage
    }

    func askToRemove() { page.askToRemove() }

    func keep() { page.keep() }

    // Marks the painting deleted; true when it worked and the page should leave.
    func confirmRemoval() async -> Bool {
        guard let id = page.confirmRemoval() else { return false }
        do {
            try await repository.delete(id: id)
            thumbnails.forget(id)
            review?.stop()
            review = nil
            return page.removalFinished(succeeded: true)
        } catch {
            return page.removalFinished(succeeded: false)
        }
    }
}
