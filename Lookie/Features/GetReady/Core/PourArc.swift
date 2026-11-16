//
//  PourArc.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// The path of one paint blob from the animal to the bucket: a straight line with a hump up the screen.
nonisolated enum PourArc {
    static func point(from start: SIMD2<Float>, to end: SIMD2<Float>, t: Float, lift: Float) -> SIMD2<Float> {
        start + (end - start) * t + SIMD2(0, -4 * lift * t * (1 - t))
    }
}
