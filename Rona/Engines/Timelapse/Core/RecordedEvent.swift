//
//  RecordedEvent.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// One paint dab, with when it happened and which character made it; the same numbers PaintLayer.stamp was given.
nonisolated struct RecordedDab: Equatable, Sendable {
    var t: Double
    var from: SIMD2<Float>
    var to: SIMD2<Float>
    var radius: Float
    var speed: Float
    var color: SIMD3<Float>
    var seed: Float
    var strokeSeed: Float
    var style: BrushStyle
    var drag: SIMD2<Float>?
    var ncaModel: Int
    var brush: CritterKind
}

// One rub of the eraser.
nonisolated struct RecordedErase: Equatable, Sendable {
    var t: Double
    var center: SIMD2<Float>
    var radius: Float
    var dt: Float
}

// One thing that happened on the canvas: paint laid or paint rubbed away.
nonisolated enum RecordedEvent: Equatable, Sendable {
    case dab(RecordedDab)
    case erase(RecordedErase)

    var t: Double {
        switch self {
        case .dab(let dab): dab.t
        case .erase(let erase): erase.t
        }
    }
}
