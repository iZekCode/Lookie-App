//
//  PaintingRecordingStore.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Where the replay of a painting is kept: the strokes, and the camera snapshots of the child; both stay on this iPad and are never backed up online.
nonisolated protocol PaintingRecordingStore: Sendable {
    func saveRecording(_ data: Data, for id: Painting.ID) async throws
    // Nothing for an unknown or deleted painting, or one saved without a replay (for example one restored from the backup).
    func recording(for id: Painting.ID) async throws -> Data?
    func saveCameraRecording(_ data: Data, for id: Painting.ID) async throws
    func cameraRecording(for id: Painting.ID) async throws -> Data?
}
