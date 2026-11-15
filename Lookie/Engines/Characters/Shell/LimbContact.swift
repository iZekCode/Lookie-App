//
//  LimbContact.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// A stretch of a limb lying on the canvas for one frame; it paints like a brush.
struct LimbContact {
    var a: SIMD2<Float>
    var b: SIMD2<Float>
    var drag: SIMD2<Float>
    var radius: Float
    var speed: Float
}
