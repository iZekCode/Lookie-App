//
//  CritterKind+Make.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

extension CritterKind {
    // Builds the animal of this kind in the given colour (its own signature colour by default).
    func make(color: SIMD3<Float>? = nil, at start: SIMD3<Float>) -> Critter {
        let color = color ?? signatureColor
        switch self {
        case .snail: return Snail(color: color, at: start)
        case .ladybug: return Ladybug(color: color, at: start)
        case .butterfly: return Butterfly(color: color, at: start)
        case .frog: return Frog(color: color, at: start)
        }
    }
}
