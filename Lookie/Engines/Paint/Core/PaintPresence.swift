//
//  PaintPresence.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

// Knows whether any paint can be seen on the canvas. Painting fills it at once; after a wipe only a map made from newer paint can call it empty, since the paint fades little by little.
nonisolated struct PaintPresence: Equatable, Sendable {
    private(set) var isBlank = true
    private var paintedAt = -1
    private var wipedAt: Int?

    // True while a wipe may have taken the last paint and the map that tells has not come yet.
    var needsMap: Bool { wipedAt != nil }

    mutating func painted(revision: Int) {
        isBlank = false
        paintedAt = revision
    }

    mutating func wiped(revision: Int) {
        guard !isBlank else { return }
        wipedAt = revision
    }

    // Returns true at the moment the last paint turns out to be gone.
    mutating func read(_ map: PaintMap) -> Bool {
        guard let wiped = wipedAt, !isBlank, map.revision > paintedAt else { return false }
        if map.isEmpty {
            isBlank = true
            wipedAt = nil
            return true
        }
        if map.revision > wiped { wipedAt = nil }
        return false
    }

    // Goes back to how it was before an undone stroke; maps of the paint that was just taken back no longer count.
    mutating func restore(_ earlier: PaintPresence, revision: Int) {
        self = earlier
        paintedAt = max(paintedAt, revision)
        if wipedAt != nil { wipedAt = revision }
    }
}
