//
//  Studio.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import CoreGraphics
import UIKit
import simd

// The look of the canvas: the weave pitch of the paint shader, and the soft light the studio sits in.
enum Studio {
    // MARK: Weave pitch of the paint shader

    static let threadsPerTile = 32
    static let weaveTileSize: Float = 0.2

    // MARK: Light

    private static func softBlob(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, color: SIMD4<Float>,
                                 scaleY: CGFloat = 1) {
        let space = CGColorSpaceCreateDeviceRGB()
        let inner = CGColor(red: CGFloat(color.x), green: CGFloat(color.y), blue: CGFloat(color.z), alpha: CGFloat(color.w))
        guard let g = CGGradient(colorsSpace: space, colors: [inner, inner.copy(alpha: 0) ?? inner] as CFArray,
                                 locations: [0, 1]) else { return }
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.scaleBy(x: 1, y: scaleY)
        ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: radius, options: [])
        ctx.restoreGState()
    }

    static func environment() -> UIImage? {
        Toybox.platformImage(Toybox.image(width: 512, height: 256) { ctx in
            let space = CGColorSpaceCreateDeviceRGB()
            let colors = [CGColor(red: 0.98, green: 0.96, blue: 0.92, alpha: 1),
                          CGColor(red: 0.85, green: 0.81, blue: 0.75, alpha: 1),
                          CGColor(red: 0.42, green: 0.32, blue: 0.24, alpha: 1)] as CFArray
            if let g = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.5, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 256), end: CGPoint(x: 0, y: 0), options: [])
            }
            softBlob(ctx, at: CGPoint(x: 150, y: 165), radius: 70, color: SIMD4(1, 1, 0.97, 1), scaleY: 1.3)
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 0.98, alpha: 1))
            ctx.fill(CGRect(x: 120, y: 130, width: 60, height: 70))
        })
    }
}
