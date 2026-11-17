//
//  HeatmapInsight.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// What one painting's heatmaps mean for a parent: for each hand, how much it was used, where it painted most, and how far it reached.
nonisolated struct HeatmapInsight: Equatable, Sendable {
    enum Use: Equatable, Sendable {
        case more, equal, less, hardly
    }

    // The canvas cut into nine parts: three columns by three rows.
    enum Zone: Equatable, Sendable {
        case topLeft, top, topRight, left, center, right, bottomLeft, bottom, bottomRight
    }

    enum Reach: Equatable, Sendable {
        case wide, normal, focused
    }

    struct Area: Equatable, Sendable {
        let zone: Zone
        let reach: Reach
        // More than a fifth of the hand's time was on the other half of the canvas.
        let crossesMiddle: Bool
    }

    struct Hand: Equatable, Sendable {
        let use: Use
        // Nil when the hand was hardly used.
        let area: Area?
    }

    // Less painting time than this (in seconds) is too little to say anything about.
    static let minimumSeconds = 5.0

    // The canvas is cut into blocks of 4 by 4 cells; a thin trail of paint touches few cells but still reaches many blocks.
    private static let blockSize = 4
    private static let blockColumns = SessionStats.heatmapColumns / blockSize
    private static let blockRows = SessionStats.heatmapRows / blockSize

    let hands: [Side: Hand]

    // `cells` is the time per canvas cell of each hand and `dominance` each hand's share of the painting; the share is worked out from the cells when it is empty. Nil when neither hand has enough painting.
    init?(cells: [Side: [Double]], dominance: [Side: Double]) {
        let size = SessionStats.heatmapColumns * SessionStats.heatmapRows
        let valid = cells.filter { $0.value.count == size }
        let seconds = valid.mapValues { $0.reduce(0, +) }
        guard seconds.values.contains(where: { $0 >= Self.minimumSeconds }) else { return nil }

        let shares = dominance.isEmpty ? Self.shares(of: seconds) : dominance
        var result: [Side: Hand] = [:]
        for side in Side.allCases {
            guard let own = valid[side], (seconds[side] ?? 0) >= Self.minimumSeconds else {
                result[side] = Hand(use: .hardly, area: nil)
                continue
            }
            let share = shares[side] ?? 0
            result[side] = Hand(use: Self.use(share: share), area: Self.area(of: own, side: side))
        }
        hands = result
    }

    // The same limit as the hand dominance: a share of the balanced limit or more is more use, the mirror share or less is less use.
    private static func use(share: Double) -> Use {
        if share >= DominanceInsight.balancedLimit { return .more }
        return 1 - share >= DominanceInsight.balancedLimit ? .less : .equal
    }

    private static func shares(of seconds: [Side: Double]) -> [Side: Double] {
        let total = seconds.values.reduce(0, +)
        guard total > 0 else { return [:] }
        return seconds.mapValues { $0 / total }
    }

    private static func area(of cells: [Double], side: Side) -> Area {
        let columns = SessionStats.heatmapColumns, rows = SessionStats.heatmapRows
        var zoneTime = [Double](repeating: 0, count: 9)
        var other = 0.0
        for (i, value) in cells.enumerated() where value > 0 {
            let column = i % columns, row = i / columns
            zoneTime[(row * 3 / rows) * 3 + column * 3 / columns] += value
            if (side == .left) == (column >= columns / 2) { other += value }
        }
        let best = zoneTime.indices.max { zoneTime[$0] < zoneTime[$1] } ?? 4
        let zones: [Zone] = [.topLeft, .top, .topRight, .left, .center, .right, .bottomLeft, .bottom, .bottomRight]
        let coverage = coverage(of: cells)
        let reach: Reach = coverage < 0.25 ? .focused : (coverage >= 0.6 ? .wide : .normal)
        return Area(zone: zones[best], reach: reach, crossesMiddle: other / cells.reduce(0, +) > 0.2)
    }

    // The share of canvas blocks that got at least one percent of the painting time.
    private static func coverage(of cells: [Double]) -> Double {
        let columns = SessionStats.heatmapColumns
        var blockTime = [Double](repeating: 0, count: blockColumns * blockRows)
        for (i, value) in cells.enumerated() where value > 0 {
            blockTime[(i / columns / blockSize) * blockColumns + (i % columns) / blockSize] += value
        }
        let total = cells.reduce(0, +)
        return Double(blockTime.filter { $0 >= total * 0.01 }.count) / Double(blockTime.count)
    }
}
