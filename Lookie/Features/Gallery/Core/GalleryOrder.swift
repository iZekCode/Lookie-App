//
//  GalleryOrder.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Decides which paintings the gallery shows and in what order, and where to stand after one is removed.
nonisolated enum GalleryOrder {
    // Paintings that are not deleted, newest first; two made at the same moment keep a steady order.
    static func shown(_ paintings: [Painting]) -> [Painting] {
        paintings
            .filter { !$0.isDeleted }
            .sorted { ($0.paintedAt, $1.id.uuidString) > ($1.paintedAt, $0.id.uuidString) }
    }

    static func removing(_ id: Painting.ID, from paintings: [Painting]) -> [Painting] {
        paintings.filter { $0.id != id }
    }

    // The place to stand after the painting at `index` is gone: the one that took its spot, or the last one.
    static func indexAfterRemoving(at index: Int, countBefore: Int) -> Int? {
        let remaining = countBefore - 1
        guard remaining > 0 else { return nil }
        return min(max(index, 0), remaining - 1)
    }

    // Moves `steps` paintings along the row, stopping at either end.
    static func stepped(from index: Int, by steps: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return min(max(index + steps, 0), count - 1)
    }
}
