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
        #expect(QuestPool.current.size(on: QuestDay(year: 2026, month: 11, day: 20)) == TemplateCatalog.authored.count)
    }

    @Test func theFigmaPicturesJoinTheQuestsOnlyFromTheirReleaseDay() {
        #expect(QuestPool.current.size(on: QuestDay(year: 2026, month: 11, day: 8)) == 39)
        #expect(QuestPool.current.size(on: QuestDay(year: 2026, month: 11, day: 19)) == 39)
        #expect(QuestPool.current.size(on: QuestDay(year: 2026, month: 11, day: 20)) == 59)
    }

    @Test func currentPoolCoversEveryTemplateSoNoneWasAppendedWithoutARelease() {
        // Adding a template to the catalog without adding a release here fails this on purpose.
        #expect(QuestPool.current.releases.last?.count == QuestPool.current.ids.count)
        #expect(QuestPool.current.version == QuestPool.current.releases.last?.version)
    }

    @Test func authoredIDsNeverReorderOrChange() {
        // Pinned on 8 Nov 2026. New templates go at the end only; this list may grow but never change in front.
        let pinned = [
            "fish", "duck", "puddle", "turtle", "wiggle", "peanut", "reach", "sprawl", "zigzag",
            "quest-rocket", "quest-house", "quest-tree", "quest-flower", "quest-ice-cream", "quest-moon",
            "quest-boat", "quest-rainbow", "quest-balloon", "quest-cupcake",
            "tpl-hati", "tpl-awan", "tpl-apel", "tpl-daun", "tpl-payung",
            "tpl-matahari", "tpl-ikan", "tpl-wajah-kucing", "tpl-mobil", "tpl-jamur",
            "tpl-kupu-kupu", "tpl-gurita", "tpl-kereta", "tpl-kura-kura", "tpl-taman-bunga",
            "tpl-istana", "tpl-dinosaurus", "tpl-pemandangan-gunung", "tpl-pemandangan-laut", "tpl-luar-angkasa",
        ]
        #expect(Array(QuestPool.current.ids.prefix(pinned.count)) == pinned)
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
