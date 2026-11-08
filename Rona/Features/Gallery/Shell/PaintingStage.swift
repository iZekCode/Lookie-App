//
//  PaintingStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import UIKit

// Drives the one-painting page: loads the picture from the iPad and removes it only after the child says yes.
@Observable
final class PaintingStage {
    private(set) var page: PaintingPage
    private(set) var image: UIImage?
    private(set) var recording: StrokeRecording?
    private(set) var replay: TimelapseStage?

    @ObservationIgnored private let repository: any GalleryRepository
    @ObservationIgnored private let recordings: (any PaintingRecordingStore)?
    @ObservationIgnored private let makeAudio: () -> GrooveEngine?
    @ObservationIgnored private let thumbnails: GalleryThumbnails
    @ObservationIgnored private var replayAudio: GrooveEngine?

    init(id: Painting.ID, repository: any GalleryRepository, recordings: (any PaintingRecordingStore)? = nil,
         makeAudio: @escaping () -> GrooveEngine? = { GrooveEngine() }) {
        page = PaintingPage(id: id)
        self.repository = repository
        self.recordings = recordings
        self.makeAudio = makeAudio
        thumbnails = GalleryThumbnails(repository: repository)
    }

    func load() async {
        image = await thumbnails.image(for: page.id, maxPixels: GalleryThumbnails.fullPixels)
        page.pictureLoaded(found: image != nil)
        if image != nil { await loadRecording() }
    }

    // A painting restored from the backup, or one saved before replays existed, has no recording and shows no replay button.
    var canReplay: Bool { recording?.canReplay == true && replay == nil }

    func startReplay() {
        guard let recording, recording.canReplay, replay == nil else { return }
        let audio = makeAudio()
        audio?.start()
        audio?.setTune(.silly)
        replayAudio = audio
        let stage = TimelapseStage(recording: recording, finalImage: image, audio: audio)
        stage.onFinish = { [weak self] in self?.endReplay() }
        replay = stage
    }

    func endReplay() {
        replay?.stop()
        replay = nil
        replayAudio?.stop()
        replayAudio = nil
    }

    private func loadRecording() async {
        guard let recordings, let data = try? await recordings.recording(for: page.id) else { return }
        recording = await Task.detached { StrokeRecording(data: data) }.value
    }

    func askToRemove() { page.askToRemove() }

    func keep() { page.keep() }

    // Marks the painting deleted; true when it worked and the page should leave.
    func confirmRemoval() async -> Bool {
        guard let id = page.confirmRemoval() else { return false }
        do {
            try await repository.delete(id: id)
            thumbnails.forget(id)
            recording = nil
            return page.removalFinished(succeeded: true)
        } catch {
            return page.removalFinished(succeeded: false)
        }
    }
}
