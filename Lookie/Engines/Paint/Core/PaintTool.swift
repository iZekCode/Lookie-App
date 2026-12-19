//
//  PaintTool.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import simd

// The four paint characters. Each has one colour, one name and its own way of painting.
nonisolated enum PaintTool: Int, CaseIterable, Codable, Equatable, Sendable {
    case ladybug, butterfly, bee, snail

    var name: String {
        switch self {
        case .ladybug: return "Kepik"
        case .butterfly: return "Kupu-kupu"
        case .bee: return "Lebah"
        case .snail: return "Siput"
        }
    }

    var critterKind: CritterKind {
        switch self {
        case .ladybug: return .ladybug
        case .butterfly: return .butterfly
        case .bee: return .bee
        case .snail: return .snail
        }
    }

    var colorIndex: Int {
        switch self {
        case .ladybug: return 0
        case .butterfly: return 1
        case .bee: return 3
        case .snail: return 4
        }
    }

    var color: SIMD3<Float> { Paint.colors[colorIndex] }

    // The paint for one frame's step from a to b along the character's path.
    func dabs(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, speed: Float) -> [BrushDab] {
        switch self {
        case .ladybug, .bee:
            return [BrushDab(from: a, to: b, radius: radius, speed: speed, style: .oil)]
        case .butterfly:
            return [BrushDab(from: a, to: b, radius: radius * 1.15, speed: speed, style: .oil)]
        case .snail:
            return [BrushDab(from: a, to: b, radius: radius * 1.3, speed: speed, style: .oil)]
        }
    }
}
