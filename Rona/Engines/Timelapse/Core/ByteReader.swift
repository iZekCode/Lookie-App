//
//  ByteReader.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Reads back what ByteWriter wrote; reading past the end sets failed and gives zero.
nonisolated struct ByteReader {
    let bytes: [UInt8]
    private(set) var offset = 0
    private(set) var failed = false

    init(bytes: [UInt8]) { self.bytes = bytes }

    var remaining: Int { bytes.count - offset }

    private mutating func take(_ n: Int) -> ArraySlice<UInt8>? {
        guard n <= remaining else {
            failed = true
            return nil
        }
        defer { offset += n }
        return bytes[offset..<offset + n]
    }

    mutating func u8() -> UInt8 { take(1)?.first ?? 0 }

    mutating func u32() -> UInt32 {
        guard let slice = take(4) else { return 0 }
        return slice.enumerated().reduce(UInt32(0)) { $0 | UInt32($1.element) << UInt32($1.offset * 8) }
    }

    mutating func f32() -> Float { Float(bitPattern: u32()) }

    mutating func f64() -> Double {
        guard let slice = take(8) else { return 0 }
        return Double(bitPattern: slice.enumerated().reduce(UInt64(0)) { $0 | UInt64($1.element) << UInt64($1.offset * 8) })
    }

    mutating func vec() -> SIMD2<Float> { SIMD2(f32(), f32()) }
}
