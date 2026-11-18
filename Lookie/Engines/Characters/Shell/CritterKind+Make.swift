//
//  CritterKind+Make.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

extension CritterKind {
    func make(color: SIMD3<Float>? = nil, at start: SIMD3<Float>) -> Critter {
        CastCritter(kind: self, color: color ?? signatureColor, at: start)
    }
}
