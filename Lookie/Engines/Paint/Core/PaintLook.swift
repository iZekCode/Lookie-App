//
//  PaintLook.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

// How the SceneKit canvas lit its wet paint, measured from its own pictures so RealityKit can show the paint the same way without lights: for each spot, the light that comes back is a sum of small terms of the paint's colour, the way its bumps lean, how rough it is, its glow and where it sits on the canvas, each times one of these numbers. `paintLook` in RealityPaintShaders.metal reads them in this order.
nonisolated struct PaintLook: Equatable, Sendable {
    // Terms of the colour times the lean of the bumps (20), terms of the shine for rough 1, rough and rough squared (3 by 20), the glow, and the colour times where the spot is across and up the canvas.
    let weights: [Float]
    // What the camera's exposure does (SceneKit's -0.5 stops).
    let exposure: Float
    // Where the paint's picture starts (its top left corner) and how big one of its pixels is, to place each spot on the canvas.
    var topLeft: SIMD2<Float> = .zero
    var pixelSize: Float = 0

    // Fitted on 80,000 spots of the SceneKit canvas at iPad size (2388 by 1668), every brush and colour: about 2.3 levels apart on average.
    static let canvas = PaintLook(weights: [
        1.38562, -0.241086, 0.907419, 0.0430794, 0.0427726, -0.249627,
        -0.326211, -0.0304984, -0.368111, -0.198732, 0.131219, -0.787197,
        0.536674, 0.236066, 0.345597, 0.896198, -0.28964, -0.582347,
        0.0518766, -0.116955, -0.0749946, 0.313795, -0.0195261, -0.0656264,
        -0.246329, -0.125242, 0.483499, 0.0107254, -0.0052579, 0.390421,
        3.82772, -1.19713, -2.34053, 0.709139, -0.685783, 0.124565,
        0.327323, -1.97985, 0.237507, 0.379911, 0.350184, -0.9825,
        0.422767, 0.204271, 0.621628, 0.0871465, -1.11395, -0.0920343,
        0.0819508, -1.47268, -11.4868, 3.97161, 6.23726, -2.57477,
        1.84676, -0.552202, -0.926596, 6.49283, -1.22254, -1.10423,
        -0.261774, 0.713822, -0.401907, -0.146698, -0.239898, 0.119935,
        0.580952, 0.104665, -0.00585062, 1.08659, 8.26722, -2.53946,
        -4.03198, 1.8524, -1.19629, 0.237074, 0.67948, -4.71504,
        0.926926, 0.726139, 0.474604, 0.0304348, 0.347867
    ], exposure: 0.707)

}
