//
//  TemplateSyncTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TemplateSyncTests {
    private actor FakeRemote: RemoteTemplates {
        var rows: [CustomTemplate]
        var failPush = false
        var failList = false
        init(_ rows: [CustomTemplate]) { self.rows = rows }
        func allTemplates() async throws -> [CustomTemplate] {
            if failList { throw URLError(.notConnectedToInternet) }
            return rows
        }
        func push(_ template: CustomTemplate) async throws {
            if failPush { throw URLError(.notConnectedToInternet) }
            rows.removeAll { $0.id == template.id }
            rows.append(template)
        }
        func setFailPush(_ fail: Bool) { failPush = fail }
        func setFailList(_ fail: Bool) { failList = fail }
    }

    private actor Counter {
        var value = 0
        func bump() { value += 1 }
    }

    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "lookie-template-sync-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private func template(_ seconds: TimeInterval = 0) -> CustomTemplate {
        CustomTemplate(title: "T", paths: ["M 0 0 L 9 9"], createdAt: Date(timeIntervalSince1970: seconds))
    }

    @Test func pushesNewTemplatesAndDownloadsMissingOnes() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let local = LocalTemplateStore(folder: dir)
        let mine = template(1), theirs = template(2)
        try await local.save(mine)
        let remote = FakeRemote([theirs])
        let changes = Counter()
        let sync = TemplateSync(local: local, remote: remote, onChange: { await changes.bump() })

        #expect(await sync.syncOnce())
        #expect(Set(await remote.rows.map(\.id)) == [mine.id, theirs.id])
        #expect(try await local.templateSnapshot().allSatisfy(\.pushed))
        #expect(try await local.templates().map(\.id) == [theirs.id, mine.id])
        #expect(await changes.value == 1)

        #expect(await sync.syncOnce())
        #expect(await changes.value == 1)
    }

    @Test func aFailedPushIsRetriedNextRound() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let local = LocalTemplateStore(folder: dir)
        let mine = template()
        try await local.save(mine)
        let remote = FakeRemote([])
        await remote.setFailPush(true)
        let sync = TemplateSync(local: local, remote: remote)

        #expect(await !sync.syncOnce())
        #expect(try await local.templateSnapshot().first?.pushed == false)
        await remote.setFailPush(false)
        #expect(await sync.syncOnce())
        #expect(await remote.rows.map(\.id) == [mine.id])
    }

    @Test func isBackedUpIsFalseWhileSomethingWaitsAndTrueAfterTheRound() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let local = LocalTemplateStore(folder: dir)
        try await local.save(template())
        let sync = TemplateSync(local: local, remote: FakeRemote([]))

        #expect(await sync.isBackedUp() == false)
        #expect(await sync.syncOnce())
        #expect(await sync.isBackedUp() == true)
    }

    @Test func isBackedUpIsNilWhenTheServerCannotBeReached() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let remote = FakeRemote([])
        await remote.setFailList(true)
        let sync = TemplateSync(local: LocalTemplateStore(folder: dir), remote: remote)

        #expect(await sync.isBackedUp() == nil)
    }
}
