//
//  CritterKind.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import simd

// The four characters that carry the paint. The raw numbers are kept from the prototype so saved recordings still match.
nonisolated enum CritterKind: Int, CaseIterable, Equatable, Sendable {
    case snail = 1
    case ladybug = 7, butterfly = 8, bee = 10

    static let gardenCast: [CritterKind] = [.ladybug, .butterfly, .bee, .snail]

    // Which of the paint colours (and which grown paint texture) this animal paints with.
    var colorIndex: Int {
        switch self {
        case .ladybug: return 0
        case .butterfly: return 1
        case .bee: return 3
        case .snail: return 4
        }
    }

    var signatureColor: SIMD3<Float> { Paint.colors[colorIndex] }
}
