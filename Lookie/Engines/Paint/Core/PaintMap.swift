//
//  PaintMap.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import simd

// A small map of the canvas that says where paint can still be seen, read from the real paint. `revision` is the paint step it was made from.
nonisolated struct PaintMap: Equatable, Sendable {
    let revision: Int
    let columns: Int
    let painted: [Bool]
    let topLeft: SIMD2<Float>
    let tile: Float

    var isEmpty: Bool { !painted.contains(true) }

    // True when a round wipe going from a to b covers a painted square of the map completely, so it surely takes paint away.
    func touches(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float) -> Bool {
        let reach = radius - tile * 0.7072
        guard reach > 0, columns > 0 else { return false }
        let rows = painted.count / columns
        let low = simd_min(a, b) - reach, high = simd_max(a, b) + reach
        let firstColumn = max(Int((low.x - topLeft.x) / tile), 0), lastColumn = min(Int((high.x - topLeft.x) / tile), columns - 1)
        let firstRow = max(Int((topLeft.y - high.y) / tile), 0), lastRow = min(Int((topLeft.y - low.y) / tile), rows - 1)
        guard firstColumn <= lastColumn, firstRow <= lastRow else { return false }
        let way = b - a
        let length = simd_length_squared(way)
        for row in firstRow...lastRow {
            for column in firstColumn...lastColumn where painted[row * columns + column] {
                let middle = topLeft + SIMD2(Float(column) + 0.5, -(Float(row) + 0.5)) * tile
                let t = length > 0 ? min(max(simd_dot(middle - a, way) / length, 0), 1) : 0
                if simd_distance(middle, a + way * t) <= reach { return true }
            }
        }
        return false
    }
}
