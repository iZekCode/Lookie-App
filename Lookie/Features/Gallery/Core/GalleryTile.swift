//
//  GalleryTile.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What the grid needs to draw one painting; the picture itself is loaded later.
nonisolated struct GalleryTile: Identifiable, Equatable, Sendable {
    let id: Painting.ID
    let paintedAt: Date
    // A painting made from a template gets a star; a free painting does not.
    let hasStar: Bool

    init(_ painting: Painting) {
        id = painting.id
        paintedAt = painting.paintedAt
        hasStar = painting.templateID != nil
    }
}
