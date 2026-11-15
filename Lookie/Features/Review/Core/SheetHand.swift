//
//  SheetHand.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// One hand over the sheet, placed in sheet space (centred, y up); speed is in sheet units per second.
nonisolated struct SheetHand: Sendable {
    var slot: Int
    var pose: HandPose
    var position: SIMD2<Float>
    var velocity: SIMD2<Float>
    var tracking: Bool
}
