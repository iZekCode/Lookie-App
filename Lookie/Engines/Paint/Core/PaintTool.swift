//
//  PaintTool.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import simd

// The characters a hand can hold: four that each paint in one colour, and the frog that wipes paint off. Unfinished paintings keep the number of the character, so new ones go last.
nonisolated enum PaintTool: Int, CaseIterable, Codable, Equatable, Sendable {
    case ladybug, butterfly, bee, snail, frog

    var name: String {
        switch self {
        case .ladybug: return "Kepik"
        case .butterfly: return "Kupu-kupu"
        case .bee: return "Lebah"
        case .snail: return "Siput"
        case .frog: return "Katak"
        }
    }

    var critterKind: CritterKind {
        switch self {
        case .ladybug: return .ladybug
        case .butterfly: return .butterfly
        case .bee: return .bee
        case .snail: return .snail
        case .frog: return .frog
        }
    }

    var wipes: Bool { self == .frog }

    var colorIndex: Int? { critterKind.colorIndex }
    var color: SIMD3<Float>? { critterKind.signatureColor }
    var pigment: SIMD3<Float>? { critterKind.pigment }

    // The paint for one frame's step from a to b along the character's path.
    func dabs(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, speed: Float) -> [BrushDab] {
        switch self {
        case .ladybug, .bee:
            return [BrushDab(from: a, to: b, radius: radius, speed: speed, style: .oil)]
        case .butterfly:
            return [BrushDab(from: a, to: b, radius: radius * 1.15, speed: speed, style: .oil)]
        case .snail:
            return [BrushDab(from: a, to: b, radius: radius * 1.3, speed: speed, style: .oil)]
        case .frog:
            return []
        }
    }
}
