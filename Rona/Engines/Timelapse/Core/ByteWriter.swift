//
//  ByteWriter.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Writes numbers as plain little-endian bytes.
nonisolated struct ByteWriter {
    var bytes: [UInt8] = []

    mutating func u8(_ v: UInt8) { bytes.append(v) }

    mutating func u32(_ v: UInt32) {
        for shift in stride(from: 0, to: 32, by: 8) { bytes.append(UInt8(truncatingIfNeeded: v >> UInt32(shift))) }
    }

    mutating func f32(_ v: Float) { u32(v.bitPattern) }

    mutating func f64(_ v: Double) {
        let bits = v.bitPattern
        for shift in stride(from: 0, to: 64, by: 8) { bytes.append(UInt8(truncatingIfNeeded: bits >> UInt64(shift))) }
    }

    mutating func vec(_ v: SIMD2<Float>) {
        f32(v.x)
        f32(v.y)
    }
}
