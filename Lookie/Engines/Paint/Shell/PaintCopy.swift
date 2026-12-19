//
//  PaintCopy.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation
import Metal

// One moment of the wet paint outside the simulation: its textures one after another in memory the GPU can read too. Nothing changes it once it is filled, so any thread may read it.
nonisolated final class PaintCopy: @unchecked Sendable {
    static let textureCount = 2

    let width: Int
    let height: Int
    let buffer: MTLBuffer

    var textureLength: Int { Self.textureLength(width: width, height: height) }

    init?(width: Int, height: Int, device: MTLDevice?) {
        let length = Self.textureLength(width: width, height: height) * Self.textureCount
        guard length > 0, let buffer = device?.makeBuffer(length: length, options: .storageModeShared) else { return nil }
        self.width = width
        self.height = height
        self.buffer = buffer
    }

    static func textureLength(width: Int, height: Int) -> Int { width * height * 8 }

    func texture(_ index: Int) -> UnsafeMutableRawBufferPointer {
        UnsafeMutableRawBufferPointer(start: buffer.contents() + index * textureLength, count: textureLength)
    }
}
