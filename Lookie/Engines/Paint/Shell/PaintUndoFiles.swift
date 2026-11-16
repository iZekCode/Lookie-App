//
//  PaintUndoFiles.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Compression
import Foundation

// Keeps the canvas copies for undo as squeezed files in the temporary folder, so the number of undo steps is limited by disk space, not by memory.
nonisolated final class PaintUndoFiles: @unchecked Sendable {
    struct Bytes: @unchecked Sendable {
        let pointer: UnsafeMutableRawPointer
    }

    // How many copies may still be on their way to disk; a stroke that begins past this joins the one before it instead of waiting.
    static let busyLimit = 2

    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("PaintUndo-\(UUID().uuidString)")
    private let lock = NSLock()
    private var busy = 0

    deinit { try? FileManager.default.removeItem(at: folder) }

    // True when a new copy may start; the caller must then call `save` for it.
    func reserve() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard busy < Self.busyLimit else { return false }
        busy += 1
        return true
    }

    // Gives the reservation back when no copy was made after all.
    func cancel() { release() }

    private func release() {
        lock.lock()
        busy -= 1
        lock.unlock()
    }

    private func url(step: Int, texture: Int) -> URL {
        folder.appendingPathComponent("\(step)-\(texture).lzfse")
    }

    // Squeezes `count` textures that lie one after another in `bytes` and writes each to its own file.
    func save(_ bytes: Bytes, textureLength: Int, count: Int, step: Int) {
        defer { release() }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        DispatchQueue.concurrentPerform(iterations: count) { index in
            let source = UnsafeRawBufferPointer(start: bytes.pointer + index * textureLength, count: textureLength)
            let capacity = textureLength + textureLength / 16 + 1024
            var packed = Data(count: capacity)
            let size = packed.withUnsafeMutableBytes { target in
                compression_encode_buffer(target.bindMemory(to: UInt8.self).baseAddress!, capacity,
                                          source.bindMemory(to: UInt8.self).baseAddress!, textureLength,
                                          nil, COMPRESSION_LZFSE)
            }
            guard size > 0 else { return }
            try? packed.prefix(size).write(to: url(step: step, texture: index))
        }
    }

    // Reads the textures of one step back into `bytes`. False when a file is missing or damaged.
    func load(into bytes: Bytes, textureLength: Int, count: Int, step: Int) -> Bool {
        let failures = LockedCount()
        DispatchQueue.concurrentPerform(iterations: count) { index in
            guard let packed = try? Data(contentsOf: url(step: step, texture: index), options: .mappedIfSafe) else {
                failures.add()
                return
            }
            let size = packed.withUnsafeBytes { source in
                compression_decode_buffer((bytes.pointer + index * textureLength).bindMemory(to: UInt8.self, capacity: textureLength),
                                          textureLength, source.bindMemory(to: UInt8.self).baseAddress!, packed.count,
                                          nil, COMPRESSION_LZFSE)
            }
            if size != textureLength { failures.add() }
        }
        return failures.value == 0
    }

    func remove(step: Int, count: Int) {
        for index in 0..<count { try? FileManager.default.removeItem(at: url(step: step, texture: index)) }
    }

    func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }
}

nonisolated private final class LockedCount: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func add() {
        lock.lock()
        count += 1
        lock.unlock()
    }
}
