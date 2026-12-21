//
//  PaintUndoFiles.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Keeps the canvas copies for undo as squeezed files in the temporary folder, so the number of undo steps is limited by disk space, not by memory.
nonisolated final class PaintUndoFiles: @unchecked Sendable {
    struct Bytes: @unchecked Sendable {
        let pointer: UnsafeMutableRawPointer
    }

    static let busyLimit = 2

    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("PaintUndo-\(UUID().uuidString)")
    private let lock = NSLock()
    private var busy = 0

    deinit { try? FileManager.default.removeItem(at: folder) }

    func reserve() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard busy < Self.busyLimit else { return false }
        busy += 1
        return true
    }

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
            try? PaintPacker.pack(source)?.write(to: url(step: step, texture: index))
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
            let target = UnsafeMutableRawBufferPointer(start: bytes.pointer + index * textureLength, count: textureLength)
            if !PaintPacker.unpack(packed, into: target) { failures.add() }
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
