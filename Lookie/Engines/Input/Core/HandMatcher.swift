//
//  HandMatcher.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

// Pairs the hands the camera sees now with the hands already followed, so each hand keeps its own character.
nonisolated enum HandMatcher {
    // costs[r][t] is how far reading r sits from where hand t should be. Returns the hand for each reading, or nil; the most pairs win, then the smallest total distance, and nothing at or past the limit pairs.
    static func assign(costs: [[Float]], limit: Float) -> [Int?] {
        var best: (count: Int, total: Float, picks: [Int?]) = (-1, 0, costs.map { _ in nil })

        func search(_ reading: Int, used: Set<Int>, picks: [Int?], count: Int, total: Float) {
            if reading == costs.count {
                if count > best.count || (count == best.count && total < best.total) {
                    best = (count, total, picks)
                }
                return
            }
            search(reading + 1, used: used, picks: picks + [nil], count: count, total: total)
            for track in costs[reading].indices where !used.contains(track) && costs[reading][track] < limit {
                search(reading + 1, used: used.union([track]), picks: picks + [track],
                       count: count + 1, total: total + costs[reading][track])
            }
        }

        search(0, used: [], picks: [], count: 0, total: 0)
        return best.picks
    }
}
