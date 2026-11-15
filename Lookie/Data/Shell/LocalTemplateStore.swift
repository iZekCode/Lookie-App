//
//  LocalTemplateStore.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// Keeps child-made templates as small files on the iPad, one per template, with whether it is backed up.
actor LocalTemplateStore: CustomTemplateRepository, LocalTemplateSyncStore {
    private struct Record: Codable {
        var template: CustomTemplate
        var pushed: Bool
    }

    private let folder: URL
    private let now: @Sendable () -> Date

    init(folder: URL? = nil, now: @escaping @Sendable () -> Date = { Date() }) {
        self.folder = folder ?? URL.applicationSupportDirectory.appending(path: "Templates", directoryHint: .isDirectory)
        self.now = now
    }

    // MARK: CustomTemplateRepository

    func templates() async throws -> [CustomTemplate] {
        allRecords().map(\.template).filter { !$0.isDeleted }
    }

    func save(_ template: CustomTemplate) async throws {
        try write(Record(template: template, pushed: false))
    }

    func delete(id: CustomTemplate.ID) async throws {
        guard var record = record(of: id) else { throw GalleryStoreError.notFound(id) }
        guard !record.template.isDeleted else { return }
        record.template.deletedAt = now()
        record.pushed = false
        try write(record)
    }

    // MARK: LocalTemplateSyncStore

    func templateSnapshot() async throws -> [LocalTemplateState] {
        allRecords().map { LocalTemplateState(template: $0.template, pushed: $0.pushed) }
    }

    func markPushed(_ id: CustomTemplate.ID) async throws {
        guard var record = record(of: id) else { throw GalleryStoreError.notFound(id) }
        record.pushed = true
        try write(record)
    }

    func saveFromRemote(_ template: CustomTemplate) async throws {
        try write(Record(template: template, pushed: true))
    }

    func applyRemoteTombstone(for id: CustomTemplate.ID) async throws {
        guard var record = record(of: id), !record.template.isDeleted else { return }
        record.template.deletedAt = now()
        record.pushed = true
        try write(record)
    }

    func resetTemplateSyncState() async throws {
        for var record in allRecords() {
            record.pushed = false
            try write(record)
        }
    }

    // Erases every template on this iPad; used when the account is deleted.
    func deleteAll() throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try FileManager.default.removeItem(at: folder)
    }

    // MARK: Files

    private func url(_ id: UUID) -> URL { folder.appending(path: "\(id.uuidString).json") }

    private func record(of id: UUID) -> Record? {
        guard let data = try? Data(contentsOf: url(id)) else { return nil }
        return try? JSONDecoder().decode(Record.self, from: data)
    }

    private func allRecords() -> [Record] {
        let entries = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return entries
            .filter { $0.pathExtension == "json" }
            .compactMap { try? JSONDecoder().decode(Record.self, from: Data(contentsOf: $0)) }
            .sorted { ($0.template.createdAt, $1.template.id.uuidString) > ($1.template.createdAt, $0.template.id.uuidString) }
    }

    private func write(_ record: Record) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(record).write(to: url(record.template.id), options: .atomic)
    }
}
