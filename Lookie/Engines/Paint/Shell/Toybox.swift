//
//  Toybox.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import CoreGraphics
import UIKit

// A kit of small pictures drawn in code: any picture from a drawing, and a soft dot or ring.
enum Toybox {
    static func image(width: Int, height: Int, draw: (CGContext) -> Void) -> CGImage? {
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        draw(ctx)
        return ctx.makeImage()
    }

    static func platformImage(_ cg: CGImage?) -> UIImage? {
        guard let cg else { return nil }
        return UIImage(cgImage: cg)
    }

    static func dot(ring: Bool = false) -> UIImage? {
        platformImage(image(width: 64, height: 64) { ctx in
            if ring {
                ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
                ctx.setLineWidth(5)
                ctx.strokeEllipse(in: CGRect(x: 6, y: 6, width: 52, height: 52))
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
                ctx.fillEllipse(in: CGRect(x: 18, y: 36, width: 12, height: 10))
            } else {
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                ctx.fillEllipse(in: CGRect(x: 4, y: 4, width: 56, height: 56))
            }
        })
    }
}
