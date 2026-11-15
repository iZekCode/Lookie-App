//
//  TemplateSyncContracts.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// What the template backup needs from the iPad and from the server; tests can swap in pretend versions.

// The child-made templates on this iPad and whether each is backed up.
nonisolated protocol LocalTemplateSyncStore: Sendable {
    // Every template, deleted ones included, newest first.
    func templateSnapshot() async throws -> [LocalTemplateState]
    func markPushed(_ id: CustomTemplate.ID) async throws
    // Saves a template that came from the server as already backed up.
    func saveFromRemote(_ template: CustomTemplate) async throws
    func applyRemoteTombstone(for id: CustomTemplate.ID) async throws
    // Forgets what was backed up, because the account changed.
    func resetTemplateSyncState() async throws
}

// The online side of the template backup.
nonisolated protocol RemoteTemplates: Sendable {
    // Every template of this account online, deleted ones included.
    func allTemplates() async throws -> [CustomTemplate]
    // Creates or updates the row, a delete included.
    func push(_ template: CustomTemplate) async throws
}
