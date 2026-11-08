//
//  StrokeRecording+Thinning.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

extension StrokeRecording {
    // Brings the recording down to a limit: erases go first, then the dabs in the middle of a smooth run, then loose dabs, then stroke ends.
    func thinned(toAtMost limit: Int) -> StrokeRecording {
        guard events.count > limit else { return self }
        var dropped = Set<Int>()

        let erases = events.indices.filter { if case .erase = events[$0] { true } else { false } }
        if erases.count > limit / 4 {
            dropped.formUnion(Self.evenly(erases, count: erases.count - limit / 4))
        }
        var need = events.count - dropped.count - limit
        guard need > 0 else { return removing(dropped, merged: []) }

        var groups: [Float: [Int]] = [:]
        for (index, event) in events.enumerated() {
            if case .dab(let dab) = event { groups[dab.strokeSeed, default: []].append(index) }
        }
        var joinable: [Int] = []
        var alone: [Int] = []
        var ends: [Int] = []
        for indices in groups.values {
            for (k, index) in indices.enumerated() {
                guard case .dab(let dab) = events[index] else { continue }
                if k == 0 || k == indices.count - 1 {
                    ends.append(index)
                } else if case .dab(let before) = events[indices[k - 1]], case .dab(let after) = events[indices[k + 1]],
                          dab.from == before.to, after.from == dab.to {
                    joinable.append(index)
                } else {
                    alone.append(index)
                }
            }
        }
        var merged = Set<Int>()
        for (pool, isMerge) in [(joinable.sorted(), true), (alone.sorted(), false), (ends.sorted(), false)] where need > 0 {
            let chosen = Self.evenly(pool, count: min(need, pool.count))
            dropped.formUnion(chosen)
            if isMerge { merged.formUnion(chosen) }
            need -= chosen.count
        }
        return removing(dropped, merged: merged)
    }

    private static func evenly(_ indices: [Int], count: Int) -> [Int] {
        guard count < indices.count else { return indices }
        guard count > 0 else { return [] }
        return indices.enumerated().compactMap { offset, index in
            (offset + 1) * count / indices.count > offset * count / indices.count ? index : nil
        }
    }

    private func removing(_ dropped: Set<Int>, merged: Set<Int>) -> StrokeRecording {
        var carried: [Float: SIMD2<Float>] = [:]
        var endedAt: [Float: SIMD2<Float>] = [:]
        var result: [RecordedEvent] = []
        result.reserveCapacity(events.count - dropped.count)
        for (index, event) in events.enumerated() {
            switch event {
            case .erase:
                if !dropped.contains(index) { result.append(event) }
            case .dab(var dab):
                let seed = dab.strokeSeed
                if dropped.contains(index) {
                    if merged.contains(index) {
                        if carried[seed] == nil || endedAt[seed] != dab.from { carried[seed] = dab.from }
                        endedAt[seed] = dab.to
                    } else {
                        carried.removeValue(forKey: seed)
                        endedAt.removeValue(forKey: seed)
                    }
                } else {
                    if let start = carried.removeValue(forKey: seed), endedAt[seed] == dab.from { dab.from = start }
                    endedAt.removeValue(forKey: seed)
                    result.append(.dab(dab))
                }
            }
        }
        return StrokeRecording(events: result)
    }
}
