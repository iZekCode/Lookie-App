//
//  PaintingSession.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation

// One painting together with the movement stats of the sitting that made it.
nonisolated struct PaintingSession: Identifiable, Equatable, Sendable {
    let painting: Painting
    let stats: SessionStats

    var id: Painting.ID { painting.id }
}
