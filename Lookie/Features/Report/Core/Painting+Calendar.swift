//
//  Painting+Calendar.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Questions about a list of paintings by day, answered without touching the disk; deleted paintings never count.
nonisolated extension Sequence where Element == Painting {
    func paintings(on day: Date, calendar: Calendar = .current) -> [Painting] {
        filter { !$0.isDeleted && calendar.isDate($0.paintedAt, inSameDayAs: day) }
            .sorted { ($0.paintedAt, $1.id.uuidString) > ($1.paintedAt, $0.id.uuidString) }
    }

    func daysWithPaintings(in month: Date, calendar: Calendar = .current) -> Set<Date> {
        Set(filter { !$0.isDeleted && calendar.isDate($0.paintedAt, equalTo: month, toGranularity: .month) }
            .map { calendar.startOfDay(for: $0.paintedAt) })
    }

    var savedTemplateIDs: Set<String> {
        Set(filter { !$0.isDeleted }.compactMap(\.templateID))
    }

    func questDays(source: any QuestSource, calendar: Calendar = .current) -> Set<Date> {
        Set(filter { !$0.isDeleted && $0.templateID == source.quest(on: $0.paintedAt).id }
            .map { calendar.startOfDay(for: $0.paintedAt) })
    }
}
