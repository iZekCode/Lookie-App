//
//  PaintPacker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Compression
import Foundation

// Squeezes paint pictures to keep them on disk (LZFSE), and opens them again.
nonisolated enum PaintPacker {
    static func pack(_ source: UnsafeRawBufferPointer) -> Data? {
        guard let start = source.bindMemory(to: UInt8.self).baseAddress else { return nil }
        let capacity = source.count + source.count / 16 + 1024
        var packed = Data(count: capacity)
        let size = packed.withUnsafeMutableBytes { target in
            compression_encode_buffer(target.bindMemory(to: UInt8.self).baseAddress!, capacity, start, source.count,
                                      nil, COMPRESSION_LZFSE)
        }
        return size > 0 ? packed.prefix(size) : nil
    }

    // False when the packed picture is damaged or not exactly as big as `target`.
    static func unpack(_ packed: Data, into target: UnsafeMutableRawBufferPointer) -> Bool {
        guard !packed.isEmpty, let start = target.bindMemory(to: UInt8.self).baseAddress else { return false }
        let size = packed.withUnsafeBytes { source in
            compression_decode_buffer(start, target.count, source.bindMemory(to: UInt8.self).baseAddress!, packed.count,
                                      nil, COMPRESSION_LZFSE)
        }
        return size == target.count
    }
}
