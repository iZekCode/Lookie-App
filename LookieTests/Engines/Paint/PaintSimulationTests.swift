//
//  PaintSimulationTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import Foundation
import Testing
import simd
@testable import Lookie

@MainActor
struct PaintSimulationTests {
    private let frame: Float = 1.0 / 60

    private func layer() -> RealityPaintLayer {
        RealityPaintLayer(center: .zero, size: SIMD2(2, 1), z: 0, pixelsAcross: 256)
    }

    // One thick band of paint across the middle, 0.8 high, left to dry.
    private func painted() -> RealityPaintLayer {
        let layer = layer()
        var style = BrushStyle.oil
        style.amount = 0.6
        style.bristles = 0
        for _ in 0..<6 {
            layer.stamp(from: SIMD2(-1, 0), to: SIMD2(1, 0), radius: 0.4, color: Paint.colors[0], speed: 1, seed: 1, style: style)
            layer.update(dt: frame)
        }
        for _ in 0..<120 { layer.update(dt: frame) }
        return layer
    }

    // How thick the paint is at each point asked for.
    private func thickness(_ layer: RealityPaintLayer, at points: [SIMD2<Float>]) async throws -> [Float] {
        let copy = try #require(await withCheckedContinuation { done in
            if !layer.copyPaint({ done.resume(returning: $0) }) { done.resume(returning: nil) }
        })
        let texels = copy.texture(0).bindMemory(to: UInt16.self)
        return points.map { p in
            let x = Int((p.x + 1) / 2 * 256), y = Int((0.5 - p.y) * 128)
            return Float(Float16(bitPattern: texels[(y * 256 + x) * 4 + 3]))
        }
    }

    private func wipe(_ layer: RealityPaintLayer, steps: Int, dt: Float, passes: Int = 1, radius: Float = 0.2) {
        for pass in 0..<passes {
            let way: Float = pass % 2 == 0 ? 1 : -1
            for k in 0..<steps {
                let a = way * (-0.9 + 1.8 * Float(k) / Float(steps)), b = way * (-0.9 + 1.8 * Float(k + 1) / Float(steps))
                layer.wipe(from: SIMD2(a, 0), to: SIMD2(b, 0), radius: radius, dt: dt)
                layer.update(dt: dt)
            }
        }
    }

    private let across: [SIMD2<Float>] = (-6...6).map { SIMD2(Float($0) * 0.1, 0) }

    @Test func onePassTakesThePaintOff() async throws {
        let layer = painted()
        let before = try await thickness(layer, at: across)
        #expect(before.allSatisfy { $0 > 0.3 })
        wipe(layer, steps: 20, dt: frame)
        #expect(try await thickness(layer, at: across).allSatisfy { $0 == 0 })
    }

    // A film nobody can see used to keep an empty looking canvas alive as an unfinished painting.
    @Test func noInvisibleFilmIsLeftBehindOrCounted() async throws {
        let layer = painted()
        layer.makesMap = true
        for _ in 0..<3 { wipe(layer, steps: 20, dt: frame, passes: 2, radius: 0.6) }
        for _ in 0..<5 {
            layer.wipe(from: SIMD2(-1, 0), to: SIMD2(1, 0), radius: 0.7, dt: frame)
            layer.update(dt: frame)
            try await Task.sleep(for: .milliseconds(60))
        }
        let start = ContinuousClock.now
        while layer.paintMap?.isEmpty != true, start.duration(to: .now) < .seconds(30) {
            layer.update(dt: frame)
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(layer.paintMap?.isEmpty == true)
        let points = stride(from: Float(-0.95), to: 0.95, by: 0.02).flatMap { x in stride(from: Float(-0.45), to: 0.45, by: 0.05).map { SIMD2(x, $0) } }
        #expect(try await thickness(layer, at: points).allSatisfy { $0 == 0 || $0 >= 0.012 })
    }

    @Test func aSingleHugeStepLeavesNoGap() async throws {
        let layer = painted()
        wipe(layer, steps: 1, dt: frame)
        #expect(try await thickness(layer, at: across).allSatisfy { $0 == 0 })
    }

    @Test func theFrameRateDoesNotChangeHowMuchGoes() async throws {
        let slow = painted(), fast = painted()
        for (layer, steps) in [(slow, 10), (fast, 40)] {
            for k in 0..<steps {
                let a = -0.9 + 0.9 * Float(k) / Float(steps), b = -0.9 + 0.9 * Float(k + 1) / Float(steps)
                layer.wipe(from: SIMD2(a, 0), to: SIMD2(b, 0), radius: 0.4, dt: 1.0 / 3 / Float(steps))
                layer.update(dt: 1.0 / 3 / Float(steps))
            }
        }
        let front: [SIMD2<Float>] = [0.15, 0.2, 0.25, 0.3].map { SIMD2($0, 0) }
        let a = try await thickness(slow, at: front), b = try await thickness(fast, at: front)
        for (x, y) in zip(a, b) { #expect(min(x, y) > 0 && abs(x - y) < 0.1 * max(x, y)) }
    }

    @Test func theWipeIsAsWideAsAskedAndNoWider() async throws {
        for radius in [Float(0.1), 0.25] {
            let layer = painted()
            wipe(layer, steps: 20, dt: frame, radius: radius)
            let inside = [SIMD2(0, radius * 0.85), SIMD2(0, -radius * 0.85)], outside = [SIMD2(0, radius * 1.12), SIMD2(0, -radius * 1.12)]
            #expect(try await thickness(layer, at: inside).allSatisfy { $0 < 0.02 })
            #expect(try await thickness(layer, at: outside).allSatisfy { $0 > 0.3 })
        }
    }

    @Test func theMapFollowsThePaintAndForgetsItAfterAClear() async throws {
        let layer = painted()
        #expect(layer.paintMap == nil)
        layer.makesMap = true
        let start = ContinuousClock.now
        while layer.paintMap == nil, start.duration(to: .now) < .seconds(30) {
            layer.update(dt: frame)
            try await Task.sleep(for: .milliseconds(10))
        }
        let map = try #require(layer.paintMap)
        #expect(!map.isEmpty)
        #expect(map.touches(from: .zero, to: .zero, radius: 0.1))
        #expect(!map.touches(from: SIMD2(0, 0.48), to: SIMD2(0, 0.48), radius: 0.03))
        layer.clear()
        #expect(layer.paintMap == nil)
        while layer.paintMap == nil, start.duration(to: .now) < .seconds(30) {
            layer.update(dt: frame)
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(layer.paintMap?.isEmpty == true)
    }
}
