//
//  CritterKind.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import simd

// The five characters: four carry paint, the frog carries none and wipes it away. The raw numbers are kept from the prototype so saved recordings still match.
nonisolated enum CritterKind: Int, CaseIterable, Equatable, Sendable {
    case snail = 1
    case ladybug = 7, butterfly = 8, bee = 10
    case frog = 11

    static let gardenCast: [CritterKind] = [.ladybug, .butterfly, .bee, .snail, .frog]
    static let painters: [CritterKind] = gardenCast.filter { $0.colorIndex != nil }

    var colorIndex: Int? {
        switch self {
        case .ladybug: return 0
        case .butterfly: return 1
        case .bee: return 3
        case .snail: return 4
        case .frog: return nil
        }
    }

    var signatureColor: SIMD3<Float>? { colorIndex.map { Paint.colors[$0] } }
    var pigment: SIMD3<Float>? { colorIndex.map(Paint.pigment) }
}
