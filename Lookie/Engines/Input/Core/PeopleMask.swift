//
//  PeopleMask.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import simd

// A small grid over the camera picture where each cell says which person covers it (0 is nobody); the top left cell comes first.
nonisolated struct PeopleMask: Sendable, Equatable {
    var width: Int
    var height: Int
    var labels: [UInt8]

    // How much of the picture one person covers, and the middle of that person.
    struct Person: Equatable, Sendable {
        var label: UInt8
        var area: Float
        var center: SIMD2<Float>
    }

    // True when the person covers the cell under the point or one within `radius` cells of it.
    func covers(_ label: UInt8, near point: SIMD2<Float>, radius: Int) -> Bool {
        let column = min(max(Int(point.x * Float(width)), 0), width - 1)
        let row = min(max(Int(point.y * Float(height)), 0), height - 1)
        for y in max(row - radius, 0)...min(row + radius, height - 1) {
            for x in max(column - radius, 0)...min(column + radius, width - 1) where labels[y * width + x] == label {
                return true
            }
        }
        return false
    }

    var people: [Person] {
        var counts: [UInt8: (count: Int, sum: SIMD2<Float>)] = [:]
        for (i, label) in labels.enumerated() where label != 0 {
            let cell = SIMD2(Float(i % width) + 0.5, Float(i / width) + 0.5)
            counts[label, default: (0, .zero)].count += 1
            counts[label, default: (0, .zero)].sum += cell
        }
        let total = Float(width * height)
        let size = SIMD2(Float(width), Float(height))
        return counts.map { label, value in
            Person(label: label, area: Float(value.count) / total, center: value.sum / Float(value.count) / size)
        }
        .sorted { $0.label < $1.label }
    }

    // The cells one person covers, as a yes or no per cell.
    func cells(of label: UInt8) -> [Bool] { labels.map { $0 == label } }
}
