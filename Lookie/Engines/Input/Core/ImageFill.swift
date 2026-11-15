//
//  ImageFill.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import CoreGraphics
import simd

// Where the camera picture lands when it fills the screen, so a point the camera found can be drawn on top of it.
nonisolated enum ImageFill {
    static func rect(imageAspect: CGFloat, in size: CGSize) -> CGRect {
        let aspect = max(imageAspect, 0.1)
        let height = max(size.width / aspect, size.height)
        let width = height * aspect
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }

    static func point(_ uv: SIMD2<Float>, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + CGFloat(uv.x) * rect.width, y: rect.minY + CGFloat(uv.y) * rect.height)
    }
}
