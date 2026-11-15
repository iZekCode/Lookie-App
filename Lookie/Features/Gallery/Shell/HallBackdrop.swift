//
//  HallBackdrop.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreImage
import UIKit

// The picture behind the paintings: a sunlit treehouse deck with leaves, branches and string lights, softly blurred.
enum HallBackdrop {
    static func image() -> UIImage? {
        let w = 1600, h = 1000
        guard let sharp = Toybox.image(width: w, height: h, draw: { ctx in
            let W = CGFloat(w), H = CGFloat(h)
            let horizon: CGFloat = 330
            var seed: UInt32 = 5
            func random() -> CGFloat {
                seed = seed &* 1_664_525 &+ 1_013_904_223
                return CGFloat(seed >> 8) / CGFloat(1 << 24)
            }
            let space = CGColorSpaceCreateDeviceRGB()
            let sky = [CGColor(red: 0.88, green: 0.95, blue: 0.62, alpha: 1),
                       CGColor(red: 0.6, green: 0.8, blue: 0.4, alpha: 1),
                       CGColor(red: 0.32, green: 0.55, blue: 0.28, alpha: 1)] as CFArray
            if let g = CGGradient(colorsSpace: space, colors: sky, locations: [0, 0.5, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: horizon), options: [])
            }
            // Three layers of leaf clumps, far and bright to near and dark.
            for (count, rMin, rMax, shade) in [(60, 60.0, 130.0, 0.95), (70, 50.0, 110.0, 0.8), (60, 40.0, 90.0, 0.62)]
                as [(Int, CGFloat, CGFloat, Float)] {
                for _ in 0..<count {
                    let r = rMin + random() * (rMax - rMin)
                    ctx.setFillColor(CGColor(red: CGFloat(0.26 * shade + 0.1 * Float(random())),
                                             green: CGFloat((0.5 + 0.25 * Float(random())) * shade),
                                             blue: CGFloat(0.2 * shade), alpha: 0.9))
                    ctx.fillEllipse(in: CGRect(x: random() * W - r, y: horizon + random() * (H - horizon) - r,
                                               width: r * 2, height: r * 1.5))
                }
            }
            // Bright gaps where the sun comes through.
            for _ in 0..<14 {
                ctx.setFillColor(CGColor(red: 1, green: 0.98, blue: 0.75, alpha: 0.55))
                let r = 30 + random() * 60
                ctx.fillEllipse(in: CGRect(x: random() * W, y: horizon + 120 + random() * 450, width: r, height: r * 0.8))
            }
            func branch(_ points: [CGPoint]) {
                ctx.setFillColor(CGColor(red: 0.42, green: 0.3, blue: 0.2, alpha: 1))
                ctx.addLines(between: points)
                ctx.closePath()
                ctx.fillPath()
            }
            branch([CGPoint(x: 0, y: 700), CGPoint(x: 360, y: 560), CGPoint(x: 380, y: 610), CGPoint(x: 0, y: 820)])
            branch([CGPoint(x: W, y: 640), CGPoint(x: W - 340, y: 520), CGPoint(x: W - 360, y: 580), CGPoint(x: W, y: 780)])
            // The deck: warm planks, a rail along the back and string lights above.
            ctx.setFillColor(CGColor(red: 0.72, green: 0.54, blue: 0.35, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: W, height: horizon))
            for k in 0..<12 {
                ctx.setFillColor(CGColor(red: 0.35, green: 0.24, blue: 0.15, alpha: 0.35))
                ctx.fill(CGRect(x: 0, y: CGFloat(k) * 28, width: W, height: 4))
            }
            ctx.setFillColor(CGColor(red: 0.5, green: 0.36, blue: 0.24, alpha: 1))
            ctx.fill(CGRect(x: 0, y: horizon, width: W, height: 14))
            ctx.fill(CGRect(x: 0, y: horizon + 150, width: W, height: 16))
            for k in 0..<24 {
                ctx.fill(CGRect(x: CGFloat(k) * 70 + 20, y: horizon, width: 14, height: 160))
            }
            for k in 0..<16 {
                let x = 50 + CGFloat(k) * 100
                let y = 900 - sin(CGFloat(k) / 15 * .pi) * 80
                ctx.setFillColor(CGColor(red: 1, green: 0.92, blue: 0.5, alpha: 0.95))
                ctx.fillEllipse(in: CGRect(x: x - 14, y: y - 14, width: 28, height: 28))
            }
        }) else { return nil }
        // Shallow depth of field: everything behind the partition is soft.
        let input = CIImage(cgImage: sharp)
        let blurred = input.clampedToExtent().applyingGaussianBlur(sigma: 9).cropped(to: input.extent)
        return Toybox.platformImage(CIContext().createCGImage(blurred, from: input.extent) ?? sharp)
    }
}
