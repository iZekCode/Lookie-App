//
//  DailyQuestSource.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Picks the quest of the day from a stable hash of the local date: the same for every child, with no stored state.
nonisolated struct DailyQuestSource: QuestSource {
    let calendar: Calendar
    let pool: QuestPool

    init(calendar: Calendar = .current, pool: QuestPool = .current) {
        self.calendar = calendar
        self.pool = pool
    }

    func quest(on date: Date) -> Quest {
        let id = questID(on: QuestDay(date, calendar: calendar))
        return Quest(id: id, title: TemplateCatalog.design(id: id)?.title ?? id)
    }

    // Even days draw from the even slots of the pool and odd days from the odd ones, so two days in a row can never match.
    func questID(on day: QuestDay) -> String {
        let size = pool.size(on: day)
        let parity = ((day.ordinal % 2) + 2) % 2
        let slots = (size - parity + 1) / 2
        let slot = Int(Self.mix(day.ordinal) % UInt64(slots))
        return pool.ids[slot * 2 + parity]
    }

    // SplitMix64 finishing steps: the same answer on every device and every launch, unlike Swift's randomly seeded Hasher.
    private static func mix(_ value: Int) -> UInt64 {
        var z = UInt64(bitPattern: Int64(value)) &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
