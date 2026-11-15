//
//  DominancePercent.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// Each hand's share as a whole percent for the screen and the PDF; when both hands painted, the two always add up to 100.
nonisolated struct DominancePercent: Equatable, Sendable {
    let left: Int
    let right: Int

    init(dominance: [Side: Double]) {
        let leftShare = dominance[.left] ?? 0, rightShare = dominance[.right] ?? 0
        left = Int((leftShare * 100).rounded())
        if leftShare + rightShare > 0, dominance[.left] != nil, dominance[.right] != nil {
            right = 100 - left
        } else {
            right = Int((rightShare * 100).rounded())
        }
    }
}
