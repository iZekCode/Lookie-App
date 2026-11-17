//
//  ReportStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import ImageIO
import Observation

// Drives the Report page: loads the paintings from this iPad, then the movement stats of the day, painting or date range being looked at.
@Observable
final class ReportStage {
    enum Mode: Equatable {
        case daily, overall
    }

    enum Phase: Equatable {
        case loading, ready, failed
    }

    private(set) var phase: Phase = .loading
    private(set) var mode: Mode = .daily
    private(set) var paintings: [Painting] = []

    private(set) var day: Date
    private(set) var selectedPaintingID: Painting.ID?
    private(set) var loadedDay: Date?

    private(set) var range: ReportRange
    private(set) var preset: ReportRange.Preset?
    private(set) var overall: OverallReport?

    @ObservationIgnored private let gallery: any GalleryRepository
    @ObservationIgnored private let statsStore: any StatsRepository
    @ObservationIgnored let calendar: Calendar
    @ObservationIgnored let today: Date
    @ObservationIgnored private var sessions: [Painting.ID: SessionStats] = [:]
    @ObservationIgnored private var statsChecked: Set<Painting.ID> = []
    @ObservationIgnored private var thumbnails: [Painting.ID: CGImage] = [:]

    init(gallery: any GalleryRepository, stats: any StatsRepository, calendar: Calendar = .indonesian, today: Date = Date()) {
        self.gallery = gallery
        statsStore = stats
        self.calendar = calendar
        self.today = calendar.startOfDay(for: today)
        day = calendar.startOfDay(for: today)
        range = ReportRange.preset(.week, endingOn: today, earliest: nil, calendar: calendar)
    }

    // MARK: Daily

    var dayPaintings: [Painting] { paintings.paintings(on: day, calendar: calendar) }
    var isDayReady: Bool { loadedDay == day }
    var isRangeReady: Bool { overall?.range == range }

    // The chosen painting with its stats; nil when none is chosen or it was made by touch.
    var selectedSession: PaintingSession? {
        guard let id = selectedPaintingID, let painting = dayPaintings.first(where: { $0.id == id }),
              let stats = sessions[id] else { return nil }
        return PaintingSession(painting: painting, stats: stats)
    }

    // All of the day's paintings, oldest first, each with its stats; a painting made by touch has none.
    var dayEntries: [(painting: Painting, stats: SessionStats?)] {
        dayPaintings.reversed().map { (painting: $0, stats: sessions[$0.id]) }
    }

    // The day's paintings with the ids given, oldest first, each with its stats when it has any; what the PDF of several paintings is made from.
    func pdfItems(for ids: Set<Painting.ID>) -> [(painting: Painting, session: PaintingSession?)] {
        dayEntries.filter { ids.contains($0.painting.id) }.map { entry in
            (painting: entry.painting, session: entry.stats.map { PaintingSession(painting: entry.painting, stats: $0) })
        }
    }

    func markedDays(in month: Date) -> Set<Date> { paintings.daysWithPaintings(in: month, calendar: calendar) }

    func load() async {
        do {
            paintings = try await gallery.paintings()
            phase = .ready
            await selectDay(day)
            if overall != nil {
                if let preset { await selectPreset(preset) } else { await buildOverall() }
            }
        } catch {
            phase = .failed
        }
    }

    func selectDay(_ chosen: Date) async {
        let target = calendar.startOfDay(for: chosen)
        day = target
        let ofDay = dayPaintings
        selectedPaintingID = ofDay.first?.id
        await loadStats(for: ofDay)
        if day == target { loadedDay = target }
    }

    func selectPainting(_ id: Painting.ID) {
        selectedPaintingID = id
    }

    // MARK: Overall

    func setMode(_ newMode: Mode) async {
        mode = newMode
        if newMode == .overall, overall == nil { await selectPreset(.week) }
    }

    func selectPreset(_ chosen: ReportRange.Preset) async {
        let earliest = paintings.filter { !$0.isDeleted }.map(\.paintedAt).min()
        preset = chosen
        range = ReportRange.preset(chosen, endingOn: today, earliest: earliest, calendar: calendar)
        await buildOverall()
    }

    func selectRange(start: Date, end: Date) async {
        preset = nil
        range = ReportRange(start: start, end: end, calendar: calendar)
        await buildOverall()
    }

    private func buildOverall() async {
        let target = range
        let wanted = paintings.filter { !$0.isDeleted }.filter {
            target.contains($0.paintedAt, calendar: calendar) || target.previous(calendar: calendar).contains($0.paintedAt, calendar: calendar)
        }
        await loadStats(for: wanted)
        guard range == target else { return }
        overall = OverallReport(range: target, paintings: paintings, stats: sessions,
                                compareWithPrevious: preset != .all, calendar: calendar)
    }

    // MARK: Stats and pictures

    // Reads the stats of some paintings once; a painting made by touch has none.
    private func loadStats(for list: [Painting]) async {
        for painting in list where !statsChecked.contains(painting.id) {
            if let stats = try? await statsStore.stats(for: painting.id) { sessions[painting.id] = stats }
            statsChecked.insert(painting.id)
        }
    }

    // A small picture of a painting for the day's strip; nil if the file is gone.
    func thumbnail(for id: Painting.ID) async -> CGImage? {
        if let cached = thumbnails[id] { return cached }
        guard let data = try? await gallery.imageData(for: id) else { return nil }
        let image = await Task.detached(priority: .utility) { Self.decode(data, maxPixels: 640) }.value
        if let image { thumbnails[id] = image }
        return image
    }

    // A painting big enough to print; nil if the file is gone. Not kept, since it is only needed once.
    func printImage(for id: Painting.ID, maxPixels: Int = 2000) async -> CGImage? {
        guard let data = try? await gallery.imageData(for: id) else { return nil }
        return await Task.detached(priority: .userInitiated) { Self.decode(data, maxPixels: maxPixels) }.value
    }

    nonisolated private static func decode(_ data: Data, maxPixels: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                                        kCGImageSourceCreateThumbnailWithTransform: true]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
