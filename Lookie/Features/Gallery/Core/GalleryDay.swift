//
//  GalleryDay.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation

// The paintings made on one day, for a section of the grid.
nonisolated struct GalleryDay: Identifiable, Equatable, Sendable {
    // The start of the day.
    let day: Date
    let tiles: [GalleryTile]

    var id: Date { day }

    // Groups paintings by the day they were made: the newest day first, and inside a day the paintings keep the order they came in.
    static func group(_ paintings: [Painting], calendar: Calendar = .current) -> [GalleryDay] {
        let byDay = Dictionary(grouping: paintings) { calendar.startOfDay(for: $0.paintedAt) }
        return byDay
            .map { GalleryDay(day: $0.key, tiles: $0.value.map(GalleryTile.init)) }
            .sorted { $0.day > $1.day }
    }
}
