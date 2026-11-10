//
//  ReviewDraft+Opened.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import CoreGraphics
import Foundation
import ImageIO

extension ReviewDraft {
    // Turns a painting from the gallery back into what the review page plays: the two saved layers, or, for a painting saved before layers existed, the whole picture on a plain white canvas.
    nonisolated static func opened(whole: CGImage, layers: PaintingLayers?, recording: StrokeRecording?,
                                   cameraTimelapse: CameraTimelapse?, now: Date = Date()) -> ReviewDraft {
        let paint = layers.flatMap { decode($0.paint) } ?? whole
        let canvas = layers.flatMap { decode($0.canvas) } ?? plain(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        return ReviewDraft(photos: CanvasPhotos(whole: whole, canvas: canvas, paint: paint), startedAt: now, endedAt: now,
                           recording: recording, cameraTimelapse: cameraTimelapse)
    }

    private nonisolated static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    private nonisolated static func plain(_ color: CGColor) -> CGImage {
        let context = CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(color)
        context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        return context.makeImage()!
    }
}
