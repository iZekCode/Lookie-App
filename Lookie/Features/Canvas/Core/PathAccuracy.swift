//
//  PathAccuracy.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import Foundation
import simd

// How well the paint follows the outline, from 0 to 1. Each spot on the outline scores by how close a brush passed while moving the way the outline goes. The score then shrinks when much of the paint near the outline went across it or up and down over it instead of along it in long steady lines. Paint far from the outline does not count. Each brush is smoothed first, so a little camera shake does not lower the score.
nonisolated struct PathAccuracy: Sendable {
    static let tight: Float = 0.3
    static let reach: Float = 0.9
    static let window: Float = 0.4
    static let step: Float = 0.05
    static let jump: Float = 1.5
    static let fullRun: Float = 2
    static let slip: Float = 0.3
    static let skip: Float = 0.5
    static let steadyEnough: Float = 0.7
    static let smoothing: Float = 0.2
    static let minAlignment = Float(cos(Double.pi / 4))
    private static let trailLimit = 400

    private struct Run {
        let part: Int
        let direction: Int
        var last: Int
        var offset: Float = 0
        var progress: Float = 0
        var travel: Float = 0
        var astray: Float = 0
    }

    private let route: GuideRoute
    private let tangents: [SIMD2<Float>]
    private let fullRuns: [Float]
    private var nearest: [Float]
    private var smoothed: [Int: SIMD2<Float>] = [:]
    private var trails: [Int: [SIMD2<Float>]] = [:]
    private var runs: [Int: Run] = [:]
    private var nearTravel: Float = 0
    private var steadyTravel: Float = 0
    private var painted = false

    init(route: GuideRoute) {
        self.route = route
        nearest = Array(repeating: .infinity, count: route.count)
        tangents = route.samples.indices.map { index in
            let along = route.samples[route.advance(index, by: 2)] - route.samples[route.advance(index, by: -2)]
            let length = simd_length(along)
            return length > 1e-6 ? along / length : .zero
        }
        fullRuns = route.parts.map { min(Self.fullRun, Float($0.count) * GuideRoute.spacing / 2) }
    }

    // What has been scored so far, small enough to keep on disk; strokes still going on count as ended.
    struct Memory: Codable, Equatable, Sendable {
        var nearest: [Float]
        var nearTravel: Float
        var steadyTravel: Float
        var painted: Bool
    }

    var memory: Memory {
        Memory(nearest: nearest, nearTravel: nearTravel,
               steadyTravel: runs.values.reduce(steadyTravel) { $0 + steadyTravel(of: $1) }, painted: painted)
    }

    // Goes on from an earlier score; false, with nothing changed, when it belongs to another outline.
    mutating func restore(_ memory: Memory) -> Bool {
        guard memory.nearest.count == nearest.count else { return false }
        nearest = memory.nearest
        nearTravel = memory.nearTravel
        steadyTravel = memory.steadyTravel
        painted = memory.painted
        return true
    }

    // Nil until a brush has painted at all.
    var score: Float? {
        guard painted else { return nil }
        let cover = nearest.reduce(0) { $0 + Self.quality(of: $1) } / Float(nearest.count)
        let steady = min(1, steadiness / Self.steadyEnough)
        return cover * steady * steady
    }

    private var steadiness: Float {
        guard nearTravel > 0 else { return 1 }
        let open = runs.values.reduce(0) { $0 + steadyTravel(of: $1) }
        return min(1, (steadyTravel + open) / nearTravel)
    }

    // Call every frame for each camera hand; a hand that is not painting ends its stroke.
    mutating func record(slot: Int, position raw: SIMD2<Float>, painting: Bool) {
        guard painting else {
            smoothed[slot] = nil
            trails[slot] = nil
            endRun(slot)
            return
        }
        painted = true
        let position = smoothed[slot].map { simd_distance($0, raw) > Self.jump ? raw : $0 + (raw - $0) * Self.smoothing } ?? raw
        smoothed[slot] = position
        var trail = trails[slot] ?? []
        var points = [position]
        if let last = trail.last {
            if simd_distance(last, position) > Self.jump {
                trail = []
                endRun(slot)
            } else {
                points = Self.spread(from: last, to: position)
            }
        }
        for point in points {
            trail.append(point)
            follow(point, slot: slot, trail: trail)
        }
        if let newest = trail.last, let back = trail.dropLast().lastIndex(where: { simd_distance($0, newest) >= Self.window }), back > 0 {
            trail.removeFirst(back)
        }
        if trail.count > Self.trailLimit { trail.removeFirst(trail.count - Self.trailLimit) }
        trails[slot] = trail
    }

    private mutating func follow(_ point: SIMD2<Float>, slot: Int, trail: [SIMD2<Float>]) {
        guard let back = trail.dropLast().lastIndex(where: { simd_distance($0, point) >= Self.window }) else { return }
        guard let near = route.nearest(to: point), near.distance <= Self.reach else { return endRun(slot) }
        let travel = simd_distance(trail[trail.count - 2], point)
        nearTravel += travel
        let along = simd_dot(simd_normalize(point - trail[back]), tangents[near.index])
        guard abs(along) >= Self.minAlignment else {
            runs[slot]?.astray += travel
            if let run = runs[slot], run.astray > Self.window { endRun(slot) }
            return
        }
        nearest[near.index] = min(nearest[near.index], near.distance)
        extendRun(slot, to: near.index, direction: along > 0 ? 1 : -1, travel: travel, distance: near.distance)
    }

    // A run is one stretch of a stroke that keeps going the same way along one line of the outline. A sharp corner does not end it, but going off the line's way for longer than a corner does, and the spots it skipped over count as passed.
    private mutating func extendRun(_ slot: Int, to index: Int, direction: Int, travel: Float, distance: Float) {
        let part = route.part(of: index)
        var run = runs[slot] ?? Run(part: part, direction: direction, last: index)
        let ahead = run.part == part
            ? Float(route.steps(from: run.last, to: index) * direction) * GuideRoute.spacing
            : .infinity
        if run.direction != direction || ahead > Self.skip || run.offset + ahead < run.progress - Self.slip {
            endRun(slot)
            run = Run(part: part, direction: direction, last: index)
        } else {
            var passed = run.last
            while passed != index && ahead > 0 {
                passed = route.advance(passed, by: direction)
                nearest[passed] = min(nearest[passed], distance)
            }
            run.offset += ahead
            run.astray = 0
            run.progress = max(run.progress, run.offset)
            run.last = index
        }
        run.travel += travel
        runs[slot] = run
    }

    private mutating func endRun(_ slot: Int) {
        guard let run = runs.removeValue(forKey: slot) else { return }
        steadyTravel += steadyTravel(of: run)
    }

    private func steadyTravel(of run: Run) -> Float {
        run.travel * min(1, run.progress / fullRuns[run.part])
    }

    private static func quality(of distance: Float) -> Float {
        if distance <= tight { return 1 }
        if distance >= reach { return 0 }
        return 1 - (distance - tight) / (reach - tight)
    }

    private static func spread(from: SIMD2<Float>, to: SIMD2<Float>) -> [SIMD2<Float>] {
        let gap = simd_distance(from, to)
        guard gap > 1e-5 else { return [] }
        let steps = max(1, Int((gap / step).rounded(.up)))
        return (1...steps).map { from + (to - from) * (Float($0) / Float(steps)) }
    }
}
