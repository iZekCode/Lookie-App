//
//  CanvasDraft.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation

// Everything about an unfinished painting except the paint itself, kept on the iPad so the child can go on after the app was closed.
nonisolated struct CanvasDraft: Codable, Sendable {
    // What belongs to this painting alone. Older drafts also hold the volumes and the like here; those are skipped, since they live in the settings of the iPad now.
    struct Settings: Codable, Equatable, Sendable {
        var cameraMode = CameraMode.overlay
    }

    static let currentVersion = 1

    var version = CanvasDraft.currentVersion
    var id: UUID
    var templateID: String?
    var startedAt: Date
    var strokeCount: Int
    var tools: [PaintTool]
    var settings: Settings
    var recorder: SessionRecorder
    var guide: VoiceGuide.Memory?
    var celebrated: Bool

    // False for an empty painting, or one written by another version of the app.
    var isUsable: Bool {
        version == Self.currentVersion && strokeCount > 0 && recorder.fitsHeatmap
    }

    // The id to go on with: the same one, or a new one when the gallery copy with that id was deleted.
    static func freshID(_ id: UUID, saved: [Painting]) -> UUID {
        saved.contains { $0.id == id && $0.isDeleted } ? UUID() : id
    }
}
