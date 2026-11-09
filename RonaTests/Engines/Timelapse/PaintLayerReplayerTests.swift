//
//  PaintLayerReplayerTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Metal
import SceneKit
import Testing
import simd
@testable import Rona

@MainActor
struct PaintLayerReplayerTests {
    private func stroke(from x0: Float, to x1: Float, at t0: Double, color: SIMD3<Float>, dabs: Int = 30) -> [RecordedEvent] {
        (0..<dabs).map { k in
            let a = x0 + (x1 - x0) * Float(k) / Float(dabs)
            let b = x0 + (x1 - x0) * Float(k + 1) / Float(dabs)
            return .dab(RecordedDab(t: t0 + Double(k) / 60, from: SIMD2(a, 0.1), to: SIMD2(b, 0.1), radius: 0.6,
                                    speed: 0.5, color: color, seed: 1, strokeSeed: Float(t0), style: .brush, drag: nil,
                                    ncaModel: 0, brush: .butterfly))
        }
    }

    private func meanRGB(_ image: CGImage, x: Int, y: Int, w: Int, h: Int) -> SIMD3<Double> {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                                bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        var sum = SIMD3<Double>(0, 0, 0)
        for j in y..<(y + h) {
            for i in x..<(x + w) {
                let o = (j * image.width + i) * 4
                sum += SIMD3(Double(bytes[o]), Double(bytes[o + 1]), Double(bytes[o + 2]))
            }
        }
        return sum / Double(w * h)
    }

    private func snapshot(_ easel: EaselScene) throws -> CGImage {
        let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
        renderer.scene = easel.scene
        renderer.pointOfView = easel.cameraNode
        return try #require(renderer.snapshot(atTime: 0, with: CGSize(width: 640, height: 400), antialiasingMode: .none).cgImage)
    }

    private func easel(for replayer: PaintLayerReplayer) -> EaselScene {
        let easel = EaselScene(scene: SCNScene(), paint: replayer.node)
        easel.fit(size: CGSize(width: 640, height: 400))
        return easel
    }

    @Test func theReplayLayerHasTheSameResolutionAsThePaintingCanvas() throws {
        let recording = StrokeRecording(events: stroke(from: -2, to: 2, at: 0, color: SIMD3(0.9, 0.1, 0.1)))
        let replayer = try #require(PaintLayerReplayer(recording: recording, timeline: recording.timeline))
        #expect(replayer.pixelsAcross == PaintLayer.defaultResolution)
    }

    @Test func theReplayShowsThePaintingAsItWasAtEachMomentNotTheFinishedPicture() throws {
        let red = SIMD3<Float>(0.9, 0.1, 0.1)
        let blue = SIMD3<Float>(0.1, 0.1, 0.9)
        let events = stroke(from: -2, to: 2, at: 0, color: red) + stroke(from: 0, to: 2, at: 1, color: blue, dabs: 20)
        let recording = StrokeRecording(events: events)
        let timeline = recording.timeline
        let replayer = try #require(PaintLayerReplayer(recording: recording, timeline: timeline))
        let easel = easel(for: replayer)

        replayer.advance(to: timeline.replayTime(forRecorded: 0.8))
        let early = meanRGB(try snapshot(easel), x: 400, y: 190, w: 100, h: 20)
        #expect(early.x > early.z + 60)

        replayer.advance(to: timeline.duration)
        let late = meanRGB(try snapshot(easel), x: 400, y: 190, w: 100, h: 20)
        #expect(late.z > late.x + 60)
    }

    @Test func resetGivesABareCanvasAgain() throws {
        let recording = StrokeRecording(events: stroke(from: -2, to: 2, at: 0, color: SIMD3(0.9, 0.1, 0.1)))
        let timeline = recording.timeline
        let replayer = try #require(PaintLayerReplayer(recording: recording, timeline: timeline))
        let easel = easel(for: replayer)
        replayer.advance(to: timeline.duration)
        let painted = meanRGB(try snapshot(easel), x: 250, y: 190, w: 140, h: 20)

        replayer.reset()
        replayer.advance(to: 0)
        for _ in 0..<10 { replayer.layer.update(dt: 1.0 / 60) }
        let bare = meanRGB(try snapshot(easel), x: 250, y: 190, w: 140, h: 20)

        #expect(painted.x > painted.z + 60)
        #expect(bare.y > painted.y + 60)
    }
}
