//
//  RomAxis.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The five degree lines of the ROM chart: even steps from just under the smallest number up to just over the biggest.
nonisolated enum RomAxis {
    private static let steps: [Double] = [1, 2, 5, 10, 20, 50, 100, 200, 500]

    static func ticks(for values: [Double]) -> [Double] {
        guard let low = values.min(), let high = values.max() else { return [] }
        let wanted = (high - low) / 4
        let step = steps.first { step in
            step >= wanted && (low / step).rounded(.down) * step + 4 * step >= high
        } ?? steps[steps.count - 1]
        let first = (low / step).rounded(.down) * step
        return (0...4).map { first + Double($0) * step }
    }
}
