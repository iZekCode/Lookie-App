//
//  CanvasDraftFiles.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation
import Metal

// Keeps the one unfinished painting as files on the iPad, never in the iCloud backup. The paint is written first and the small record that points to it last, in one go, so when the app dies halfway the record still points to the painting before it.
actor CanvasDraftFiles {
    // The record on disk: the painting, and which files hold its paint.
    private struct Record: Codable {
        var draft: CanvasDraft
        var width: Int
        var height: Int
        var paint: [String]
    }

    // Reads only the version, so a record of another app version is never half understood.
    private struct Stamp: Decodable {
        struct Draft: Decodable { var version: Int }
        var draft: Draft
    }

    private let folder: URL
    private let pixelsAcross: Int
    private var lastTicket = 0

    init(folder: URL? = nil, pixelsAcross: Int = PaintSimulation.defaultResolution) {
        self.folder = folder ?? URL.applicationSupportDirectory.appending(path: "Draft", directoryHint: .isDirectory)
        self.pixelsAcross = pixelsAcross
    }

    private var recordURL: URL { folder.appending(path: "draft.plist") }

    // Saves and deletes are numbered in the order the child caused them; one that arrives after a newer one is dropped, so a slow save can never bring a deleted painting back. With no `paint` the paint on disk stays.
    func save(_ draft: CanvasDraft, paint: PaintCopy?, ticket: Int) -> Bool {
        guard ticket > lastTicket, draft.isUsable else { return false }
        do {
            if let paint {
                try write(draft, paint)
            } else {
                guard var record = record() else { return false }
                record.draft = draft
                try write(record)
            }
        } catch {
            removeLeftovers()
            return false
        }
        lastTicket = ticket
        removeLeftovers()
        return true
    }

    func remove(ticket: Int) {
        guard ticket > lastTicket else { return }
        lastTicket = ticket
        removeAll()
    }

    // True when there is a painting to go on with; anything damaged or from another version is cleared away.
    func check() -> Bool {
        guard let record = record(), record.paint.allSatisfy({ FileManager.default.fileExists(atPath: url($0).path) }) else {
            removeAll()
            return false
        }
        removeLeftovers()
        return true
    }

    // Reads the whole painting back; nil, and cleared away, when a part of it is damaged.
    func open() -> OpenedCanvasDraft? {
        guard let record = record(),
              let paint = PaintCopy(width: record.width, height: record.height, device: MTLCreateSystemDefaultDevice()) else {
            removeAll()
            return nil
        }
        let urls = record.paint.map(url)
        let whole = Self.eachTexture { index in
            guard let packed = try? Data(contentsOf: urls[index], options: .mappedIfSafe) else { return false }
            return PaintPacker.unpack(packed, into: paint.texture(index))
        }
        guard whole else {
            removeAll()
            return nil
        }
        return OpenedCanvasDraft(draft: record.draft, paint: paint)
    }

    // MARK: Files

    private func url(_ name: String) -> URL { folder.appending(path: name) }

    private func record() -> Record? {
        let decoder = PropertyListDecoder()
        guard let data = try? Data(contentsOf: recordURL),
              let stamp = try? decoder.decode(Stamp.self, from: data), stamp.draft.version == CanvasDraft.currentVersion,
              let record = try? decoder.decode(Record.self, from: data), record.draft.isUsable,
              record.width == pixelsAcross, record.height > 0, record.height <= record.width * 4,
              record.paint.count == PaintCopy.textureCount else { return nil }
        return record
    }

    private func write(_ draft: CanvasDraft, _ paint: PaintCopy) throws {
        try makeFolder()
        let name = UUID().uuidString
        let names = (0..<PaintCopy.textureCount).map { "\(name)-\($0).lzfse" }
        let urls = names.map(url)
        let whole = Self.eachTexture { index in
            guard let packed = PaintPacker.pack(UnsafeRawBufferPointer(paint.texture(index))) else { return false }
            return (try? packed.write(to: urls[index], options: .atomic)) != nil
        }
        guard whole else { throw CocoaError(.fileWriteUnknown) }
        try write(Record(draft: draft, width: paint.width, height: paint.height, paint: names))
    }

    private func write(_ record: Record) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(record).write(to: recordURL, options: .atomic)
    }

    private func makeFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var folder = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }

    // Deletes paint files the record does not point to: the painting before this one, or a save that was cut off.
    private func removeLeftovers() {
        let kept = Set(record()?.paint ?? [])
        let entries = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for entry in entries where entry != recordURL && entry.lastPathComponent != recordURL.lastPathComponent
            && !kept.contains(entry.lastPathComponent) {
            try? FileManager.default.removeItem(at: entry)
        }
    }

    private func removeAll() {
        try? FileManager.default.removeItem(at: recordURL)
        try? FileManager.default.removeItem(at: folder)
    }

    // Works on the textures side by side; true when every one went well.
    private static func eachTexture(_ work: @Sendable (Int) -> Bool) -> Bool {
        let results = UnsafeMutableBufferPointer<Bool>.allocate(capacity: PaintCopy.textureCount)
        results.initialize(repeating: false)
        defer { results.deallocate() }
        nonisolated(unsafe) let shared = results
        DispatchQueue.concurrentPerform(iterations: PaintCopy.textureCount) { shared[$0] = work($0) }
        return results.allSatisfy { $0 }
    }
}
