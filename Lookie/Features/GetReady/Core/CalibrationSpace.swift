//
//  CalibrationSpace.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import simd

// Turns a spot on the camera picture into a spot in the 3D layer, where the picture is one unit tall and the middle is the origin.
nonisolated enum CalibrationSpace {
    static func scenePoint(_ uv: SIMD2<Float>, aspect: Float) -> SIMD2<Float> {
        SIMD2((uv.x - 0.5) * aspect, 0.5 - uv.y)
    }
}
