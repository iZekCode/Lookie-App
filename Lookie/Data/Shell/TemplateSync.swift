//
//  TemplateSync.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// One backup round for child-made templates; the sync engine runs it next to the paintings.
nonisolated struct TemplateSync: Sendable {
    let local: any LocalTemplateSyncStore
    let remote: any RemoteTemplates
    // Told when templates arrived or were deleted from another device, so the picker can refresh.
    var onChange: @Sendable () async -> Void = {}

    // True when everything went through.
    func syncOnce() async -> Bool {
        do {
            let theirs = try await remote.allTemplates()
            let snapshot = try await local.templateSnapshot()
            var succeeded = true
            var changed = false
            for action in TemplateSyncPlan.actions(local: snapshot, remote: theirs) {
                do {
                    switch action {
                    case .push(let id):
                        guard let item = snapshot.first(where: { $0.template.id == id }) else { continue }
                        try await remote.push(item.template)
                        try await local.markPushed(id)
                    case .applyRemoteTombstone(let id):
                        try await local.applyRemoteTombstone(for: id)
                        changed = true
                    case .download(let id):
                        guard let template = theirs.first(where: { $0.id == id }) else { continue }
                        try await local.saveFromRemote(template)
                        changed = true
                    }
                } catch {
                    succeeded = false
                }
            }
            if changed { await onChange() }
            return succeeded
        } catch {
            return false
        }
    }

    // True when nothing is left to send or fetch, false when something waits, nil when the server cannot be reached.
    func isBackedUp() async -> Bool? {
        guard let theirs = try? await remote.allTemplates(), let snapshot = try? await local.templateSnapshot() else { return nil }
        return TemplateSyncPlan.actions(local: snapshot, remote: theirs).isEmpty
    }
}
