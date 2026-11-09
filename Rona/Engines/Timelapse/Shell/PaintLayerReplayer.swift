//
//  PaintLayerReplayer.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// Lays the recorded dabs again, in order, on a small paint layer of its own, so every colour looks as it did at that moment.
final class PaintLayerReplayer {
    private static let frameTime = 1.0 / 60
    private static let settleFrames = 120

    let layer: PaintLayer
    let pixelsAcross: Int
    var node: SCNNode { layer.node }

    private let events: [RecordedEvent]
    private let timeline: ReplayTimeline
    private var next = 0
    private var recordedCursor = 0.0
    private var settled = false

    // Nil when the paint layer cannot run (no Metal); the page then shows the finished picture only.
    init?(recording: StrokeRecording, timeline: ReplayTimeline, pixelsAcross: Int = PaintLayer.defaultResolution) {
        events = recording.events
        self.timeline = timeline
        self.pixelsAcross = pixelsAcross
        layer = PaintLayer(center: CanvasLayout.canvasCenter, size: CanvasLayout.canvasSize,
                           z: CanvasLayout.canvasZ + 0.0015, pixelsAcross: pixelsAcross)
        guard layer.isAvailable else { return nil }
    }

    // Shows the painting as it was this many replay seconds in; later calls only move forward until reset.
    func advance(to replayTime: Double) {
        guard !events.isEmpty else { return }
        let target = timeline.recordedTime(forReplay: replayTime)
        while recordedCursor <= target {
            let frameEnd = recordedCursor + Self.frameTime
            while next < events.count, events[next].t < frameEnd {
                issue(events[next])
                next += 1
            }
            layer.update(dt: Float(Self.frameTime))
            recordedCursor = frameEnd
        }
        if replayTime >= timeline.duration, !settled {
            settled = true
            for _ in 0..<Self.settleFrames { layer.update(dt: Float(Self.frameTime)) }
        }
    }

    func reset() {
        layer.clear()
        next = 0
        recordedCursor = 0
        settled = false
    }

    private func issue(_ event: RecordedEvent) {
        switch event {
        case .dab(let d):
            layer.stamp(from: d.from, to: d.to, radius: d.radius, color: d.color, speed: d.speed, seed: d.seed,
                        style: d.style, drag: d.drag, strokeSeed: d.strokeSeed, ncaModel: d.ncaModel)
        case .erase(let e):
            layer.erase(at: e.center, radius: e.radius, dt: e.dt)
        }
    }
}
