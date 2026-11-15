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

    var signatureColor: SIMD3<Float> {
        switch self {
        case .ladybug: return Paint.colors[0]
        case .butterfly: return Paint.colors[1]
        case .bee: return Paint.colors[3]
        case .snail: return Paint.colors[4]
        }
    }
}
