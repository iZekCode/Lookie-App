//
//  HeatmapChip.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation

// A button under the heatmap that picks one painting of the day; the paintings are numbered from the first one made.
nonisolated struct HeatmapChip: Identifiable, Equatable, Sendable {
    let id: Painting.ID
    let number: Int
    let paintedAt: Date

    // The chips for a day's sessions (newest first, as the report keeps them); none when there is only one painting to choose from.
    static func chips(for sessions: [PaintingSession]) -> [HeatmapChip] {
        guard sessions.count > 1 else { return [] }
        return sessions.reversed().enumerated().map {
            HeatmapChip(id: $0.element.id, number: $0.offset + 1, paintedAt: $0.element.painting.paintedAt)
        }
    }
}
