//
//  ReportStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import ImageIO
import Observation

// Drives the Report page: loads the paintings from this iPad, then the movement stats of the chosen day only.
@Observable
final class ReportStage {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    private(set) var phase: Phase = .loading
    private(set) var paintings: [Painting] = []
    private(set) var month: Date
    private(set) var selected: Date
    private(set) var loadedDay: Date?

    @ObservationIgnored private let gallery: any GalleryRepository
    @ObservationIgnored private let statsStore: any StatsRepository
    @ObservationIgnored private let quests: any QuestSource
    @ObservationIgnored let calendar: Calendar
    @ObservationIgnored private var sessions: [Painting.ID: SessionStats] = [:]
    @ObservationIgnored private var statsChecked: Set<Painting.ID> = []
    @ObservationIgnored private var thumbnails: [Painting.ID: CGImage] = [:]

    init(gallery: any GalleryRepository, stats: any StatsRepository, quests: any QuestSource = DailyQuestSource(),
         calendar: Calendar = .indonesian, today: Date = Date()) {
        self.gallery = gallery
        statsStore = stats
        self.quests = quests
        self.calendar = calendar
        selected = calendar.startOfDay(for: today)
        month = calendar.startOfDay(for: today)
    }

    var markedDays: Set<Date> { paintings.daysWithPaintings(in: month, calendar: calendar) }
    var questDays: Set<Date> { paintings.questDays(source: quests, calendar: calendar) }
    var isDayReady: Bool { loadedDay == selected }

    var report: DayReport {
        DayReport(day: selected, paintings: paintings, sessions: sessions,
                  questID: quests.quest(on: selected).id, calendar: calendar)
    }

    // The stats of the chosen day's paintings that have any, newest first.
    var daySessions: [PaintingSession] {
        report.paintings.compactMap { painting in sessions[painting.id].map { PaintingSession(painting: painting, stats: $0) } }
    }

    func load() async {
        do {
            paintings = try await gallery.paintings()
            phase = .ready
            await loadSelectedDay()
        } catch {
            phase = .failed
        }
    }

    func select(_ day: Date) {
        selected = calendar.startOfDay(for: day)
    }

    func shiftMonth(by months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: month) else { return }
        month = next
    }

    // Reads the stats of the chosen day's paintings once; a painting made by touch has none.
    func loadSelectedDay() async {
        let day = selected
        for painting in paintings.paintings(on: day, calendar: calendar) where !statsChecked.contains(painting.id) {
            if let stats = try? await statsStore.stats(for: painting.id) { sessions[painting.id] = stats }
            statsChecked.insert(painting.id)
        }
        if selected == day { loadedDay = day }
    }

    // A small picture of a painting for the day's strip; nil if the file is gone.
    func thumbnail(for id: Painting.ID) async -> CGImage? {
        if let cached = thumbnails[id] { return cached }
        guard let data = try? await gallery.imageData(for: id) else { return nil }
        let image = await Task.detached(priority: .utility) { Self.decode(data, maxPixels: 320) }.value
        if let image { thumbnails[id] = image }
        return image
    }

    nonisolated private static func decode(_ data: Data, maxPixels: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                                        kCGImageSourceCreateThumbnailWithTransform: true]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
