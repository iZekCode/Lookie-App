//
//  HeatmapImage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation

// Turns painting time per canvas cell into a tiny glow picture, one pixel per cell.
nonisolated enum HeatmapImage {
    // Colour of the glow: both hands are green, the left hand blue and the right hand orange, lighter where less was painted.
    static func rgba(cells: [Double], tint: Side?) -> [UInt8]? {
        guard cells.count == SessionStats.heatmapColumns * SessionStats.heatmapRows,
              let peak = cells.max(), peak > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: cells.count * 4)
        for (i, value) in cells.enumerated() where value > 0 {
            let t = (value / peak).squareRoot()
            let alpha = 0.25 + 0.75 * t
            let rgb: (Double, Double, Double)
            switch tint {
            case nil: rgb = (0.55 - 0.40 * t, 0.85 - 0.20 * t, 0.30 - 0.20 * t)
            case .left?: rgb = (0.55 - 0.45 * t, 0.80 - 0.35 * t, 1.0 - 0.10 * t)
            case .right?: rgb = (1.0, 0.75 - 0.40 * t, 0.25 - 0.25 * t)
            }
            pixels[i * 4] = UInt8(rgb.0 * alpha * 255)
            pixels[i * 4 + 1] = UInt8(rgb.1 * alpha * 255)
            pixels[i * 4 + 2] = UInt8(rgb.2 * alpha * 255)
            pixels[i * 4 + 3] = UInt8(alpha * 255)
        }
        return pixels
    }

    // Nil when nothing was painted, so the page can say so instead of showing a blank frame.
    static func make(cells: [Double], tint: Side?) -> CGImage? {
        guard var pixels = rgba(cells: cells, tint: tint) else { return nil }
        let columns = SessionStats.heatmapColumns, rows = SessionStats.heatmapRows
        return pixels.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: columns, height: rows, bitsPerComponent: 8,
                      bytesPerRow: columns * 4, space: CGColorSpaceCreateDeviceRGB(),
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage()
        }
    }
}
