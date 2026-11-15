//
//  TemplateSketch.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import simd

// A picture's outline fitted into a box from 0 to 1 with y pointing down, ready to draw as a small preview.
nonisolated struct TemplateSketch: Equatable, Sendable {
    let lines: [[CGPoint]]
    let eyes: [CGPoint]

    init(art: OutlineArt) {
        let shape = art.shape(center: SIMD2(0.5, 0.5), size: SIMD2(1, 1))
        func place(_ p: SIMD2<Float>) -> CGPoint { CGPoint(x: CGFloat(p.x), y: CGFloat(1 - p.y)) }
        lines = shape.lines.map { $0.map(place) }
        eyes = shape.eyes.map(place)
    }
}
