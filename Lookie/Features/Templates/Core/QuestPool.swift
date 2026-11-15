//
//  QuestPool.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The templates the daily quest may pick, in the order they were authored. Entries are only ever appended, and each append is a new release with its own start day, so earlier days never change.
nonisolated struct QuestPool: Sendable {
    // From `firstDay` on, the first `count` ids are in the pool.
    struct Release: Equatable, Sendable {
        let version: Int
        let firstDay: QuestDay
        let count: Int
    }

    let ids: [String]
    let releases: [Release]

    var version: Int { releases.last?.version ?? 0 }

    init(ids: [String], releases: [Release]) {
        precondition(!releases.isEmpty, "a pool needs a first release")
        precondition(zip(releases, releases.dropFirst()).allSatisfy { $0.firstDay < $1.firstDay && $0.count <= $1.count },
                     "releases must start later and only grow")
        precondition(releases.allSatisfy { $0.count >= 2 && $0.count <= ids.count }, "a release must hold 2 or more known ids")
        self.ids = ids
        self.releases = releases
    }

    // How many ids are in the pool on this day.
    func size(on day: QuestDay) -> Int {
        releases.last { $0.firstDay <= day }?.count ?? releases[0].count
    }

    // Version 1: the first 39 templates from the start. Version 2: the twenty Figma pictures (59 in all) from 20 Nov 2026. Append a release here whenever the catalog grows.
    static let current = QuestPool(
        ids: TemplateCatalog.authored.map(\.id),
        releases: [
            Release(version: 1, firstDay: QuestDay(ordinal: 0), count: 39),
            Release(version: 2, firstDay: QuestDay(year: 2026, month: 11, day: 20), count: 59),
        ]
    )
}
