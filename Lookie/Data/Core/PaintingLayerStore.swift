//
//  PaintingLayerStore.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The paint alone and the bare canvas of a saved painting, as PNG files kept only on this iPad.
nonisolated struct PaintingLayers: Equatable, Sendable {
    var paint: Data
    var canvas: Data
}

// Where the two extra pictures of a painting are kept; they are never backed up online.
nonisolated protocol PaintingLayerStore: Sendable {
    func saveLayers(_ layers: PaintingLayers, for id: Painting.ID) async throws
    // Nothing for an unknown or deleted painting, or one saved before layers existed.
    func layers(for id: Painting.ID) async throws -> PaintingLayers?
}
