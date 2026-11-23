//
//  GuideRoute.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import simd

// The outline to trace as evenly spaced points, with the lines it is made of; the guide measures every hand against it.
nonisolated struct GuideRoute: Sendable {
    static let spacing: Float = 0.1

    let samples: [SIMD2<Float>]
    let parts: [Range<Int>]
    private let closed: [Bool]
    private let partOf: [Int]

    init?(lines: [[SIMD2<Float>]]) {
        var samples: [SIMD2<Float>] = []
        var parts: [Range<Int>] = []
        var closed: [Bool] = []
        var partOf: [Int] = []
        for line in lines {
            guard let first = line.first, let last = line.last else { continue }
            var points = Self.resample(line)
            guard points.count >= 2 else { continue }
            let isClosed = points.count > 8 && simd_distance(first, last) < Self.spacing * 0.5
            if isClosed, let end = points.last, simd_distance(end, points[0]) < Self.spacing * 0.6 { points.removeLast() }
            parts.append(samples.count..<(samples.count + points.count))
            closed.append(isClosed)
            partOf += Array(repeating: parts.count - 1, count: points.count)
            samples += points
        }
        guard !samples.isEmpty else { return nil }
        self.samples = samples
        self.parts = parts
        self.closed = closed
        self.partOf = partOf
    }

    var count: Int { samples.count }

    func part(of index: Int) -> Int { partOf[index] }

    func advance(_ index: Int, by steps: Int) -> Int {
        let range = parts[partOf[index]]
        if closed[partOf[index]] {
            let length = range.count
            return range.lowerBound + (((index - range.lowerBound + steps) % length) + length) % length
        }
        return min(max(index + steps, range.lowerBound), range.upperBound - 1)
    }

    // How many points along one line it takes to get from one point to another; on a closed line it goes the short way round, and going backwards counts below zero.
    func steps(from start: Int, to end: Int) -> Int {
        let part = partOf[start]
        let gap = end - start
        guard closed[part] else { return gap }
        let length = parts[part].count
        let ahead = ((gap % length) + length) % length
        return ahead > length / 2 ? ahead - length : ahead
    }

    func nearest(to point: SIMD2<Float>, where include: (Int) -> Bool = { _ in true }) -> (index: Int, distance: Float)? {
        var best: (index: Int, distance: Float)?
        for index in samples.indices where include(index) {
            let d = simd_distance(samples[index], point)
            if best == nil || d < best!.distance { best = (index, d) }
        }
        return best
    }

    func direction(at index: Int, forward: Bool, span: Int = 6) -> GuideDirection? {
        let ahead = advance(index, by: forward ? span : -span)
        let vector = samples[ahead] - samples[index]
        return simd_length(vector) < 1e-4 ? nil : GuideDirection(vector: vector)
    }

    // How far the line keeps going the same way (climbing, falling, right or left) from this point, up to 6 units.
    func straightRun(from index: Int, forward: Bool) -> Float {
        guard let first = direction(at: index, forward: forward)?.group else { return 0 }
        var current = index
        var length: Float = 0
        var wrong = 0
        for _ in 0..<parts[partOf[index]].count {
            let next = advance(current, by: forward ? 1 : -1)
            guard next != current else { break }
            current = next
            length += Self.spacing
            if direction(at: current, forward: forward)?.group != first {
                wrong += 1
                if wrong >= 3 { break }
            } else {
                wrong = 0
            }
            if length >= 6 { break }
        }
        return length
    }

    // Even steps along a line, keeping its first point and about its last.
    private static func resample(_ line: [SIMD2<Float>]) -> [SIMD2<Float>] {
        guard let first = line.first else { return [] }
        var out = [first]
        var from = first
        var since: Float = 0
        for to in line.dropFirst() {
            var segment = simd_distance(from, to)
            while since + segment >= spacing {
                from += (to - from) * ((spacing - since) / segment)
                out.append(from)
                segment = simd_distance(from, to)
                since = 0
            }
            since += segment
            from = to
        }
        if let last = line.last, let tail = out.last, simd_distance(tail, last) > spacing * 0.3 { out.append(last) }
        return out
    }
}
