//
//  CanvasPhotoBoothTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import CoreGraphics
import RealityKit
import Testing
import simd
@testable import Lookie

@MainActor
struct CanvasPhotoBoothTests {
    @Test func photographsAPaintedCanvasThreeWays() throws {
        let paint = RealityPaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize,
                                      z: CanvasLayout.canvasZ, pixelsAcross: 256, showing: .look(.canvas))
        paint.stamp(from: SIMD2(-1, 0), to: SIMD2(1, 0.3), radius: 0.2, color: PaintTool.ladybug.color,
                    speed: 1, seed: 0.5)
        for _ in 0..<10 { paint.update(dt: 1.0 / 60) }
        let easel = RealityEasel(paint: paint.entity)
        let booth = easel.photoBooth(paint: paint.entity)
        let photos = try #require(booth.photos(pixels: 320))
        #expect(photos.whole.width == 320)
        #expect(photos.canvas.width == 320 && photos.paint.width == 320)
        let ratio = Double(photos.whole.height) / Double(photos.whole.width)
        #expect(abs(ratio - Double(CanvasLayout.canvasSize.y / CanvasLayout.canvasSize.x)) < 0.01)
    }

    @Test func aHiddenBoardIsStillPhotographedAsWhiteFabric() throws {
        let paint = RealityPaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize,
                                      z: CanvasLayout.canvasZ, pixelsAcross: 256, showing: .look(.canvas))
        paint.stamp(from: SIMD2(-1, 0), to: SIMD2(1, 0.3), radius: 0.2, color: PaintTool.ladybug.color,
                    speed: 1, seed: 0.5)
        for _ in 0..<10 { paint.update(dt: 1.0 / 60) }
        let easel = RealityEasel(paint: paint.entity)
        easel.setBoardVisible(false)
        let booth = easel.photoBooth(paint: paint.entity)
        let photos = try #require(booth.photos(pixels: 320))
        let corner = try #require(Self.cornerBrightness(photos.canvas))
        #expect(corner > 200)
    }

    private static func cornerBrightness(_ image: CGImage) -> Int? {
        var pixel = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(image, in: CGRect(x: -20, y: -20, width: image.width, height: image.height))
        return Int(pixel[0])
    }
}
