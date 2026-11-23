//
//  QuestPoolTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct QuestPoolTests {
    private let start = QuestDay(year: 1970, month: 1, day: 1)

    @Test func currentPoolIsTheWholeCatalogInAuthoredOrder() {
        #expect(QuestPool.current.ids == TemplateCatalog.authored.map(\.id))
        #expect(QuestPool.current.size(on: QuestDay(year: 2026, month: 11, day: 20)) == 39)
    }

    @Test func currentPoolCoversEveryTemplateSoNoneWasAppendedWithoutARelease() {
        #expect(QuestPool.current.releases.last?.count == QuestPool.current.ids.count)
        #expect(QuestPool.current.version == QuestPool.current.releases.last?.version)
    }

    @Test func authoredIDsNeverReorderOrChange() {
        let pinned = [
            "tpl-01-geo-ellipse", "tpl-02-balloon-outline", "tpl-03-geo-kite", "tpl-04-geo-rhombus", "tpl-05-circle",
            "tpl-06-geo-octagon", "tpl-07-flower-outline", "tpl-08-geo-triangle", "tpl-09-heart", "tpl-10-star-outline",
            "tpl-11-flower-yellow", "tpl-12-geo-square", "tpl-13-geo-star", "tpl-14-geo-trefoil", "tpl-15-tube",
            "tpl-16-geo-semicircle", "tpl-17-note", "tpl-18-geo-trapeze", "tpl-19-bow-2", "tpl-20-rabbit-2",
            "tpl-21-rabbit", "tpl-22-butterfly", "tpl-23-mochi", "tpl-24-star-yellow", "tpl-25-cloud-2",
            "tpl-26-frog", "tpl-27-flower-pink", "tpl-28-heart-orange", "tpl-29-apple", "tpl-30-chick",
            "tpl-31-cat", "tpl-33-bear", "tpl-34-strawberry-2", "tpl-35-hamster", "tpl-36-flower-blue-1",
            "tpl-37-bear-2", "tpl-38-flower-small", "tpl-39-sun", "tpl-40-dog",
        ]
        #expect(QuestPool.current.ids == pinned)
    }

    @Test func sizeFollowsTheReleaseInForceOnThatDay() {
        let ids = (0..<20).map { "t\($0)" }
        let pool = QuestPool(ids: ids, releases: [
            .init(version: 1, firstDay: start, count: 10),
            .init(version: 2, firstDay: QuestDay(year: 2027, month: 1, day: 1), count: 14),
            .init(version: 3, firstDay: QuestDay(year: 2027, month: 6, day: 1), count: 20),
        ])
        #expect(pool.version == 3)
        #expect(pool.size(on: QuestDay(year: 2026, month: 12, day: 31)) == 10)
        #expect(pool.size(on: QuestDay(year: 2027, month: 1, day: 1)) == 14)
        #expect(pool.size(on: QuestDay(year: 2027, month: 5, day: 31)) == 14)
        #expect(pool.size(on: QuestDay(year: 2027, month: 6, day: 1)) == 20)
        #expect(pool.size(on: QuestDay(year: 1999, month: 1, day: 1)) == 10)
    }
}
