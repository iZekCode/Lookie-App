//
//  TemplateSyncPlan.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// One child-made template as this iPad sees it, and whether its latest change is online.
nonisolated struct LocalTemplateState: Equatable, Sendable {
    let template: CustomTemplate
    let pushed: Bool
}

nonisolated enum TemplateSyncAction: Equatable, Sendable {
    case push(UUID)
    case applyRemoteTombstone(UUID)
    case download(UUID)
}

// Compares this iPad's templates with the online ones; a delete always wins.
nonisolated enum TemplateSyncPlan {
    static func actions(local: [LocalTemplateState], remote: [CustomTemplate]) -> [TemplateSyncAction] {
        let remoteByID = Dictionary(remote.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var actions: [TemplateSyncAction] = []

        for item in local {
            let id = item.template.id
            let theirs = remoteByID[id]
            if item.template.isDeleted {
                if let theirs, !theirs.isDeleted { actions.append(.push(id)) }
                continue
            }
            if theirs?.isDeleted == true {
                actions.append(.applyRemoteTombstone(id))
            } else if !item.pushed || theirs == nil {
                actions.append(.push(id))
            }
        }

        let localIDs = Set(local.map(\.template.id))
        let missing = remote.filter { !localIDs.contains($0.id) && !$0.isDeleted }
            .sorted { ($0.createdAt, $1.id.uuidString) > ($1.createdAt, $0.id.uuidString) }
        actions += missing.map { .download($0.id) }
        return actions
    }
}
