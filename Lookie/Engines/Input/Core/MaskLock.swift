//
//  MaskLock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

// Picks the one child in front of the iPad from the people mask and keeps following the shape that overlaps the child's last shape the most.
nonisolated struct MaskLock: Sendable {
    static let minArea: Float = 0.08
    static let minOverlap: Float = 0.2
    static let grace: Double = 0.5

    private(set) var childCells: [Bool]?
    private var lastSeen: Double = 0

    var isLocked: Bool { childCells != nil }

    // Returns the child's label in this mask, or nil when the child is not in it or nobody is locked yet.
    mutating func update(_ mask: PeopleMask, at time: Double) -> UInt8? {
        let people = mask.people
        if let previous = childCells, previous.count == mask.labels.count {
            let best = people
                .map { ($0.label, Self.overlap(previous, mask.cells(of: $0.label))) }
                .max { $0.1 < $1.1 }
            if let best, best.1 >= Self.minOverlap {
                keep(mask.cells(of: best.0), at: time)
                return best.0
            }
            if time - lastSeen <= Self.grace { return nil }
        }
        childCells = nil
        let inPlace = people.filter {
            $0.area >= Self.minArea && abs($0.center.x - 0.5) <= DistanceGate.centerTolerance
        }
        guard inPlace.count == 1 else { return nil }
        keep(mask.cells(of: inPlace[0].label), at: time)
        return inPlace[0].label
    }

    mutating func reset() { childCells = nil }

    // How much two shapes share, from 0 (nothing) to 1 (the same cells).
    static func overlap(_ a: [Bool], _ b: [Bool]) -> Float {
        var both = 0
        var either = 0
        for (x, y) in zip(a, b) {
            if x && y { both += 1 }
            if x || y { either += 1 }
        }
        return either == 0 ? 0 : Float(both) / Float(either)
    }

    private mutating func keep(_ cells: [Bool], at time: Double) {
        childCells = cells
        lastSeen = time
    }
}
