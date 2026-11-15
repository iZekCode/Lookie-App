//
//  Mix.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// Slides from a to b as t goes from 0 to 1.
nonisolated func mix(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ t: Float) -> SIMD3<Float> { a + (b - a) * t }
