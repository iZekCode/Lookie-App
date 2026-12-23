//
//  CanvasDraftFilesTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation
import Metal
import Testing
@testable import Lookie

struct CanvasDraftFilesTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "DraftTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func files() -> CanvasDraftFiles { CanvasDraftFiles(folder: folder, pixelsAcross: 32) }

    private func draft(strokes: Int = 1) -> CanvasDraft {
        CanvasDraft(id: UUID(), templateID: nil, startedAt: Date(timeIntervalSince1970: 0), strokeCount: strokes, tools: [.bee, .snail],
                    settings: CanvasDraft.Settings(), recorder: SessionRecorder(mirrored: true), guide: nil, celebrated: false)
    }

    private func paint(_ value: UInt8) throws -> PaintCopy {
        let copy = try #require(PaintCopy(width: 32, height: 20, device: MTLCreateSystemDefaultDevice()))
        for index in 0..<PaintCopy.textureCount {
            copy.texture(index).copyBytes(from: (0..<copy.textureLength).map { UInt8($0 % 50) &+ value &+ UInt8(index) })
        }
        return copy
    }

    private func bytes(_ copy: PaintCopy) -> [[UInt8]] { (0..<PaintCopy.textureCount).map { Array(copy.texture($0)) } }

    private func names() -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted() }

    @Test func thePaintAndTheRecordComeBackAfterARestart() async throws {
        let saved = draft(strokes: 3), copy = try paint(9)
        #expect(await files().save(saved, paint: copy, ticket: 1))
        let again = files()
        #expect(await again.check())
        let opened = try #require(await again.open())
        #expect(opened.draft.id == saved.id)
        #expect(opened.draft.strokeCount == 3)
        #expect(bytes(opened.paint) == bytes(copy))
    }

    @Test func onlyTheLatestPaintingIsKept() async throws {
        let files = files()
        let last = draft()
        #expect(await files.save(draft(), paint: try paint(1), ticket: 1))
        #expect(await files.save(last, paint: try paint(2), ticket: 2))
        #expect(names().count == 1 + PaintCopy.textureCount)
        #expect(await files.open()?.draft.id == last.id)
    }

    @Test func aRecordAloneKeepsThePaint() async throws {
        let files = files()
        let copy = try paint(4)
        #expect(await !files.save(draft(), paint: nil, ticket: 1))
        #expect(await files.save(draft(), paint: copy, ticket: 2))
        #expect(await files.save(draft(strokes: 8), paint: nil, ticket: 3))
        let opened = try #require(await files.open())
        #expect(opened.draft.strokeCount == 8)
        #expect(bytes(opened.paint) == bytes(copy))
    }

    @Test func aSaveCutOffHalfwayLeavesTheOneBefore() async throws {
        let before = draft()
        #expect(await files().save(before, paint: try paint(1), ticket: 1))
        try Data([1, 2, 3]).write(to: folder.appending(path: "half-0.lzfse"))
        let again = files()
        #expect(await again.check())
        #expect(await again.open()?.draft.id == before.id)
        #expect(!names().contains("half-0.lzfse"))
    }

    @Test func aSlowSaveCannotBringADeletedPaintingBack() async throws {
        let files = files()
        await files.remove(ticket: 2)
        #expect(await !files.save(draft(), paint: try paint(1), ticket: 1))
        #expect(await !files.check())
        #expect(await files.save(draft(), paint: try paint(1), ticket: 4))
        await files.remove(ticket: 3)
        #expect(await files.check())
    }

    @Test func removingLeavesNothingOnTheIPad() async throws {
        let files = files()
        #expect(await files.save(draft(), paint: try paint(1), ticket: 1))
        await files.remove(ticket: 2)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
        #expect(await files.open() == nil)
    }

    @Test func damagedPaintIsIgnoredAndCleared() async throws {
        let files = files()
        #expect(await files.save(draft(), paint: try paint(1), ticket: 1))
        let name = try #require(names().first { $0.hasSuffix(".lzfse") })
        try Data([9, 9, 9, 9]).write(to: folder.appending(path: name))
        #expect(await files.open() == nil)
        #expect(await !files.check())
    }

    @Test func missingPaintIsNotOffered() async throws {
        let files = files()
        #expect(await files.save(draft(), paint: try paint(1), ticket: 1))
        let name = try #require(names().first { $0.hasSuffix(".lzfse") })
        try FileManager.default.removeItem(at: folder.appending(path: name))
        #expect(await !files.check())
    }

    @Test(arguments: [Data(), Data("not a painting".utf8)]) func aDamagedRecordIsIgnored(_ junk: Data) async throws {
        #expect(await files().save(draft(), paint: try paint(1), ticket: 1))
        try junk.write(to: folder.appending(path: "draft.plist"))
        #expect(await !files().check())
        #expect(names().isEmpty)
    }

    @Test func aRecordOfAnotherVersionIsIgnored() async throws {
        #expect(await files().save(draft(), paint: try paint(1), ticket: 1))
        let url = folder.appending(path: "draft.plist")
        var record = try #require(try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
        var inner = try #require(record["draft"] as? [String: Any])
        inner["version"] = 0
        record["draft"] = inner
        try PropertyListSerialization.data(fromPropertyList: record, format: .binary, options: 0).write(to: url)
        #expect(await !files().check())
    }

    @Test func paintOfAnotherSizeIsIgnored() async throws {
        #expect(await files().save(draft(), paint: try paint(1), ticket: 1))
        #expect(await !CanvasDraftFiles(folder: folder, pixelsAcross: 64).check())
    }

    @Test func theFolderStaysOutOfTheBackup() async throws {
        #expect(await files().save(draft(), paint: try paint(1), ticket: 1))
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }
}
