//
//  ReviewDraftOpenedTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import CoreGraphics
import UIKit
import Testing
@testable import Rona

struct ReviewDraftOpenedTests {
    private static let format: UIGraphicsImageRendererFormat = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return format
    }()

    private func image(width: Int, height: Int) -> CGImage {
        UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: Self.format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }.cgImage!
    }

    private func png(width: Int, height: Int) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: Self.format).pngData { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    @Test func savedLayersBecomeThePhotos() {
        let whole = image(width: 40, height: 30)
        let layers = PaintingLayers(paint: png(width: 20, height: 10), canvas: png(width: 8, height: 4))
        let draft = ReviewDraft.opened(whole: whole, layers: layers, recording: nil, cameraTimelapse: nil)
        #expect(draft.photos.whole.width == 40)
        #expect(draft.photos.paint.width == 20)
        #expect(draft.photos.canvas.width == 8)
    }

    @Test func noLayersMeansTheWholePictureOnAPlainCanvas() {
        let whole = image(width: 40, height: 30)
        let draft = ReviewDraft.opened(whole: whole, layers: nil, recording: nil, cameraTimelapse: nil)
        #expect(draft.photos.paint.width == 40)
        #expect(draft.photos.canvas.width == 2)
    }

    @Test func layersThatDoNotReadFallBackToo() {
        let whole = image(width: 40, height: 30)
        let layers = PaintingLayers(paint: Data([1, 2]), canvas: Data([3]))
        let draft = ReviewDraft.opened(whole: whole, layers: layers, recording: nil, cameraTimelapse: nil)
        #expect(draft.photos.paint.width == 40)
        #expect(draft.photos.canvas.width == 2)
    }

    @Test func theRecordingComesAlong() {
        let recording = StrokeRecording.sample()
        let draft = ReviewDraft.opened(whole: image(width: 4, height: 3), layers: nil, recording: recording, cameraTimelapse: nil)
        #expect(draft.recording == recording)
    }
}
