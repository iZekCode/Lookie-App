//
//  LocalTemplateStoreTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct LocalTemplateStoreTests {
    private func makeFolder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "lookie-templates-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private func template(_ seconds: TimeInterval) -> CustomTemplate {
        CustomTemplate(title: "T\(Int(seconds))", paths: ["M 0 0 L 9 9"], createdAt: Date(timeIntervalSince1970: seconds))
    }

    @Test func savedTemplatesComeBackNewestFirst() async throws {
        let folder = makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalTemplateStore(folder: folder)
        let old = template(1), new = template(2)
        try await store.save(old)
        try await store.save(new)
        #expect(try await store.templates() == [new, old])
        #expect(try await store.templateSnapshot().map(\.pushed) == [false, false])
    }

    @Test func deleteKeepsATombstoneToBackUp() async throws {
        let folder = makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalTemplateStore(folder: folder, now: { Date(timeIntervalSince1970: 50) })
        let saved = template(1)
        try await store.save(saved)
        try await store.markPushed(saved.id)
        try await store.delete(id: saved.id)
        #expect(try await store.templates().isEmpty)
        let snapshot = try await store.templateSnapshot()
        #expect(snapshot.first?.template.deletedAt == Date(timeIntervalSince1970: 50))
        #expect(snapshot.first?.pushed == false)
    }

    @Test func remoteTemplatesArriveBackedUpAndResetForgetsIt() async throws {
        let folder = makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalTemplateStore(folder: folder)
        let theirs = template(1)
        try await store.saveFromRemote(theirs)
        #expect(try await store.templateSnapshot() == [LocalTemplateState(template: theirs, pushed: true)])
        try await store.resetTemplateSyncState()
        #expect(try await store.templateSnapshot().first?.pushed == false)
        try await store.deleteAll()
        #expect(try await store.templateSnapshot().isEmpty)
    }
}
