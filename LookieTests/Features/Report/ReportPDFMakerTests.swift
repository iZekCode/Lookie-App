//
//  ReportPDFMakerTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 12/11/26.
//

import CoreGraphics
import Foundation
import PDFKit
import SwiftUI
import Testing
import UIKit
@testable import Lookie

@MainActor
struct ReportPDFMakerTests {
    private let calendar: Calendar = {
        var calendar = Calendar.indonesian
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }()

    private var day: Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: 12, hour: 10, minute: 15))! }

    private func stats(seed: Int = 1) -> SessionStats {
        var s = SessionStats()
        s.duration = 240
        s.romDegrees = [.left: 100, .right: 130]
        s.pinchSeconds = [.left: 30, .right: 90]
        var left = [UInt16](repeating: 0, count: 640), right = left
        for col in 0..<32 { for row in [3, 8, 14] { left[row * 32 + col] = 150; right[(row + 1) * 32 + (31 - col)] = 200 } }
        s.sideHeatmaps = [.left: left, .right: right]
        s.heatmap = zip(left, right).map { $0 + $1 }
        return s
    }

    private func picture() -> CGImage? {
        let context = CGContext(data: nil, width: 160, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.setFillColor(CGColor(red: 0.9, green: 0.4, blue: 0.2, alpha: 1))
        context?.fill(CGRect(x: 0, y: 0, width: 160, height: 100))
        return context?.makeImage()
    }

    private func document(_ url: URL?) throws -> PDFDocument {
        let file = try #require(url)
        return try #require(PDFDocument(url: file))
    }

    private func expectA4Pages(_ document: PDFDocument, count: Int = 1) throws {
        #expect(document.pageCount == count)
        for index in 0..<document.pageCount {
            let box = try #require(document.page(at: index)).bounds(for: .mediaBox)
            #expect(abs(box.width - 595.28) < 0.5)
            #expect(abs(box.height - 841.89) < 0.5)
        }
    }

    @Test func paintingReportIsOneA4PageWithItsInsights() throws {
        let painting = Painting(paintedAt: day)
        let session = PaintingSession(painting: painting, stats: stats())
        let document = try document(ReportPDFMaker.painting(painting, image: picture(), session: session, calendar: calendar))
        try expectA4Pages(document)
        #expect(document.string?.contains("Lookie") == true)
    }

    @Test func paintingMadeByTouchStillGetsAReport() throws {
        let painting = Painting(paintedAt: day)
        try expectA4Pages(document(ReportPDFMaker.painting(painting, image: nil, session: nil, calendar: calendar)))
    }

    @Test func severalPaintingsGiveOneA4PageWithAllTheirPictures() async throws {
        let first = Painting(paintedAt: day), second = Painting(paintedAt: day.addingTimeInterval(600)), third = Painting(paintedAt: day.addingTimeInterval(1200))
        let items: [(painting: Painting, session: PaintingSession?)] = [
            (first, PaintingSession(painting: first, stats: stats())), (second, nil), (third, PaintingSession(painting: third, stats: stats())),
        ]
        var asked: [Painting.ID] = []
        let url = await ReportPDFMaker.paintings(items, image: { id in asked.append(id); return picture() }, day: day, calendar: calendar)
        try expectA4Pages(document(url), count: 1)
        #expect(asked == [first.id, second.id, third.id])
        #expect(url?.lastPathComponent == ReportPDFName.paintings(count: 3, on: day, calendar: calendar))
    }

    @Test func paintingsMadeByTouchAloneStillGetAPage() async throws {
        let a = Painting(paintedAt: day), b = Painting(paintedAt: day.addingTimeInterval(600))
        let url = await ReportPDFMaker.paintings([(a, nil), (b, nil)], image: { _ in picture() }, day: day, calendar: calendar)
        try expectA4Pages(document(url))
    }

    @Test func onePaintingGetsTheNameOfASinglePaintingReport() async throws {
        let only = Painting(paintedAt: day)
        let url = await ReportPDFMaker.paintings([(only, PaintingSession(painting: only, stats: stats()))], image: { _ in picture() }, day: day, calendar: calendar)
        try expectA4Pages(document(url))
        #expect(url?.lastPathComponent == ReportPDFName.painting(at: only.paintedAt, calendar: calendar))
    }

    @Test func noPaintingGivesNoFile() async {
        let url = await ReportPDFMaker.paintings([], image: { _ in nil }, day: day, calendar: calendar)
        #expect(url == nil)
    }

    @Test func overallReportIsOneA4Page() throws {
        var paintings: [Painting] = []
        var all: [Painting.ID: SessionStats] = [:]
        for offset in 0..<6 {
            let painting = Painting(paintedAt: calendar.date(byAdding: .day, value: -offset, to: day)!)
            paintings.append(painting)
            all[painting.id] = stats()
        }
        let range = ReportRange(start: calendar.date(byAdding: .day, value: -6, to: day)!, end: day, calendar: calendar)
        let overall = OverallReport(range: range, paintings: paintings, stats: all, compareWithPrevious: true, calendar: calendar)
        try expectA4Pages(document(ReportPDFMaker.overall(overall, preset: nil, calendar: calendar, today: day)))
    }

    // MARK: Fit

    // The page content must be no taller than the room under the letterhead, or it would run into the footer.
    private func height<Content: View>(of content: Content) -> CGFloat {
        let host = UIHostingController(rootView: content.frame(width: PDFPage<EmptyView>.contentWidth).fixedSize(horizontal: false, vertical: true))
        let h = host.sizeThatFits(in: CGSize(width: PDFPage<EmptyView>.contentWidth, height: 5000)).height
        return h
    }

    @Test func everyPageFitsTheSheet() {
        let budget = PDFPage<EmptyView>.contentHeight
        for count in [1, 2, 3, 5, 9, 30] {
            let paintings = (0..<count).map { Painting(paintedAt: day.addingTimeInterval(Double($0) * 600)) }
            let items: [PDFPaintingPage.Item] = paintings.map { ($0, picture(), PaintingSession(painting: $0, stats: stats())) }
            #expect(height(of: PDFPaintingPage(items: items, calendar: calendar, now: day).pageContent) <= budget)
        }
        let touch = Painting(paintedAt: day)
        #expect(height(of: PDFPaintingPage(items: [(touch, nil, nil)], calendar: calendar, now: day).pageContent) <= budget)

        let many = (0..<30).map { Painting(paintedAt: day.addingTimeInterval(Double($0) * 600)) }
        var all: [Painting.ID: SessionStats] = [:]
        for painting in many { all[painting.id] = stats() }
        let range = ReportRange(start: calendar.date(byAdding: .day, value: -30, to: day)!, end: day, calendar: calendar)
        let overall = OverallReport(range: range, paintings: many, stats: all, compareWithPrevious: true, calendar: calendar)
        let words = OverallReportWords(overall: overall, calendar: calendar, today: day)
        #expect(height(of: PDFOverallPage(words: words, periodTitle: "x", now: day).pageContent) <= budget)
    }
}
