//
//  ReviewDraft.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// A finished painting that is not saved yet; the canvas page builds it and hands it to the review page.
nonisolated struct ReviewDraft {
    let id: UUID
    let photos: CanvasPhotos
    var stats: SessionStats?
    var templateID: String?
    var startedAt: Date
    var endedAt: Date
    var recording: StrokeRecording?
    var cameraTimelapse: CameraTimelapse?

    init(id: UUID = UUID(), photos: CanvasPhotos, stats: SessionStats? = nil, templateID: String? = nil,
         startedAt: Date, endedAt: Date, recording: StrokeRecording? = nil,
         cameraTimelapse: CameraTimelapse? = nil) {
        self.id = id
        self.photos = photos
        self.stats = stats
        self.templateID = templateID
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.recording = recording
        self.cameraTimelapse = cameraTimelapse
    }

    var hasRecording: Bool { recording != nil }

    // The gallery record this draft becomes when it is saved; the painting is dated by when it ended.
    var painting: Painting {
        Painting(id: id, templateID: templateID, paintedAt: endedAt, hasRecording: hasRecording)
    }
}
