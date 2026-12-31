//
//  WipeBook.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 31/12/26.
//

import simd

// The wipe each hand has in progress. A wipe starts only when it first touches paint, and never from a short tap, so rubbing an empty canvas or tapping for the buttons leaves nothing to take back.
nonisolated struct WipeBook: Sendable {
    static let tapTime: Float = 0.3

    private var last: [Int: SIMD2<Float>] = [:]
    private var held: [Int: Float] = [:]
    private(set) var activeSlots: Set<Int> = []

    // Where this frame's piece of the wipe begins: the end of the piece before it, or right here.
    func from(slot: Int, at p: SIMD2<Float>) -> SIMD2<Float> { last[slot] ?? p }

    func isWiping(slot: Int) -> Bool { activeSlots.contains(slot) }

    // Counts how long the frog has been held down; false while it could still be a tap.
    mutating func hold(slot: Int, dt: Float) -> Bool {
        held[slot, default: 0] += dt
        return held[slot, default: 0] > Self.tapTime
    }

    mutating func moved(slot: Int, to p: SIMD2<Float>) { last[slot] = p }

    mutating func start(slot: Int) { activeSlots.insert(slot) }

    @discardableResult
    mutating func finish(slot: Int) -> Bool {
        last[slot] = nil
        held[slot] = nil
        return activeSlots.remove(slot) != nil
    }
}
