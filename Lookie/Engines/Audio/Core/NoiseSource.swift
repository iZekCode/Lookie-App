//
//  NoiseSource.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// A tiny repeatable random-noise maker for the synth: the same start gives the same hiss every time.
nonisolated struct NoiseSource {
    private var seed: UInt32 = 0x9E37_79B9

    // The next value between -1 and 1.
    mutating func next() -> Float {
        seed ^= seed << 13
        seed ^= seed >> 17
        seed ^= seed << 5
        return Float(seed) / Float(UInt32.max) * 2 - 1
    }
}
