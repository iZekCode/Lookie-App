//
//  ReportPDFMaker.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// Draws the report pages onto A4 sheets and saves them as a PDF file in the temporary folder; each call gives the file, or nil if it could not be written.
@MainActor
enum ReportPDFMaker {
    static func painting(_ painting: Painting, image: CGImage?, session: PaintingSession?, calendar: Calendar, now: Date = Date()) -> URL? {
        let page = PDFPaintingPage(painting: painting, image: image, session: session, calendar: calendar, now: now)
        return write([AnyView(page)], name: ReportPDFName.painting(at: painting.paintedAt, calendar: calendar))
    }

    static func daily(day: Date, entries: [(painting: Painting, stats: SessionStats?)], calendar: Calendar, now: Date = Date()) -> URL? {
        let page = PDFDailyPage(day: day, sessions: entries, calendar: calendar, now: now)
        var pages = [AnyView(page)]
        if entries.count > PDFSessionListBox.inlineLimit {
            pages.append(AnyView(PDFDailyListPage(day: day, items: page.items, calendar: calendar, now: now)))
        }
        return write(pages, name: ReportPDFName.daily(day, calendar: calendar))
    }

    static func overall(_ overall: OverallReport, preset: ReportRange.Preset?, calendar: Calendar, today: Date, now: Date = Date()) -> URL? {
        let words = OverallReportWords(overall: overall, calendar: calendar, today: today)
        let title = OverallReportWords.periodTitle(range: overall.range, preset: preset, calendar: calendar)
        let page = PDFOverallPage(words: words, periodTitle: title, now: now)
        return write([AnyView(page)], name: ReportPDFName.overall(overall.range, calendar: calendar))
    }

    private static func write(_ pages: [AnyView], name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
        let size = CGSize(width: PDFPage<EmptyView>.width, height: PDFPage<EmptyView>.height)
        var box = CGRect(origin: .zero, size: size)
        let info = [kCGPDFContextCreator: "Lookie"] as CFDictionary
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, info) else { return nil }
        for page in pages {
            let renderer = ImageRenderer(content: page)
            renderer.proposedSize = ProposedViewSize(size)
            renderer.render { _, draw in
                pdf.beginPDFPage(nil)
                draw(pdf)
                pdf.endPDFPage()
            }
        }
        pdf.closePDF()
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
