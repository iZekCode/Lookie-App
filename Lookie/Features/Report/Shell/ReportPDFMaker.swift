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
        let page = PDFPaintingPage(items: [(painting, image, session)], calendar: calendar, now: now)
        return write([AnyView(page)], name: ReportPDFName.painting(at: painting.paintedAt, calendar: calendar))
    }

    // One sheet for all the paintings given, in the order given: their pictures together and the average of their numbers.
    static func paintings(_ items: [(painting: Painting, session: PaintingSession?)], image: (Painting.ID) async -> CGImage?,
                          day: Date, calendar: Calendar, now: Date = Date()) async -> URL? {
        guard let first = items.first else { return nil }
        var loaded: [PDFPaintingPage.Item] = []
        for item in items { loaded.append((item.painting, await image(item.painting.id), item.session)) }
        let page = PDFPaintingPage(items: loaded, calendar: calendar, now: now)
        let name = items.count == 1
            ? ReportPDFName.painting(at: first.painting.paintedAt, calendar: calendar)
            : ReportPDFName.paintings(count: items.count, on: day, calendar: calendar)
        return write([AnyView(page)], name: name)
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
