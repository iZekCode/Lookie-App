//
//  DailyReportView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The "Aktivitas harian" page: the paintings of one day and the numbers of the chosen painting.
struct DailyReportView: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let router: AppRouter
    @State private var choosingDay = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32 * scale) {
                topRow
                if !stage.isDayReady {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(.top, 80 * scale)
                } else if stage.dayPaintings.isEmpty {
                    emptyDay
                } else {
                    PaintingCarousel(stage: stage, router: router)
                    estimateHeading
                    if stage.selectedSession == nil {
                        Text("Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                            .scaledFont(size: 26 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.gray)
                    }
                    numbers
                    RomCard(degrees: stage.selectedSession?.stats.romDegrees ?? [:])
                    HeatmapCard(session: stage.selectedSession)
                }
            }
            .padding(.horizontal, ReportScrollFade.sideRoom * scale)
            .padding(.top, ReportScrollFade.height * scale)
            .padding(.bottom, 64 * scale)
        }
        .scrollIndicators(.hidden)
        .reportScrollFade()
    }

    @ViewBuilder private var numbers: some View {
        let playTime = PlayTimeCard(seconds: stage.selectedSession?.stats.duration)
        let accuracy = PathAccuracyCard(accuracy: stage.selectedSession?.stats.pathAccuracy)
        let hands = HandDominanceCard(dominance: stage.selectedSession?.dominance ?? [:])
        if typeSize >= .xxLarge {
            VStack(spacing: 24 * scale) {
                playTime
                accuracy
                hands
            }
        } else {
            HStack(alignment: .top, spacing: 25 * scale) {
                playTime.frame(width: 382 * scale)
                accuracy.frame(width: 382 * scale)
                hands
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var estimateHeading: some View {
        VStack(alignment: .leading, spacing: 12 * scale) {
            Text("Estimasi Pengukuran")
                .scaledFont(size: 34 * scale, weight: .bold)
                .foregroundStyle(ReportColors.ink)
                .accessibilityAddTraits(.isHeader)
            Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                .scaledFont(size: 20 * scale, weight: .regular)
                .foregroundStyle(ReportColors.gray)
        }
    }

    private var topRow: some View {
        let dateButton = ReportDateButton(title: dateTitle) { choosingDay = true }
            .popover(isPresented: $choosingDay) {
                RangeCalendar(calendar: stage.calendar, month: stage.day, marked: stage.markedDays(in:),
                              highlighted: ReportRange(start: stage.day, end: stage.day, calendar: stage.calendar)) { day in
                    choosingDay = false
                    Task { await stage.selectDay(day) }
                }
            }
        return ReportTopRow(title: "Hasil Lukisan", subtitle: paintedTitle) {
            dateButton
            if !stage.dayPaintings.isEmpty {
                ReportPDFButton(choices: pdfChoices, picker: pdfPicker)
            }
        }
    }

    private var pdfChoices: [ReportPDFChoice] {
        guard let painting = stage.dayPaintings.first(where: { $0.id == stage.selectedPaintingID }) else { return [] }
        return [ReportPDFChoice(title: "Laporan lukisan ini") { await paintingPDF(painting) }]
    }

    private var pdfPicker: ReportPDFPicker {
        ReportPDFPicker(paintings: stage.dayPaintings, calendar: stage.calendar, thumbnail: { await stage.thumbnail(for: $0) }) { ids in
            await ReportPDFMaker.paintings(stage.pdfItems(for: ids), image: { await stage.printImage(for: $0, maxPixels: ids.count == 1 ? 2000 : 1000) },
                                           day: stage.day, calendar: stage.calendar)
        }
    }

    private func paintingPDF(_ painting: Painting) async -> URL? {
        let image = await stage.printImage(for: painting.id)
        return ReportPDFMaker.painting(painting, image: image, session: stage.selectedSession, calendar: stage.calendar)
    }

    private var paintedTitle: String? {
        guard let painting = stage.dayPaintings.first(where: { $0.id == stage.selectedPaintingID }) else { return nil }
        let style = Date.FormatStyle(locale: .current, calendar: stage.calendar, timeZone: stage.calendar.timeZone)
        let date = painting.paintedAt.formatted(style.day(.twoDigits).month(.wide).year())
        let time = painting.paintedAt.formatted(style.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        return "\(date) · \(time)"
    }

    private var dateTitle: String {
        stage.day.formatted(Date.FormatStyle(locale: .current, calendar: stage.calendar, timeZone: stage.calendar.timeZone)
            .day(.twoDigits).month(.wide).year())
    }

    private var emptyDay: some View {
        ReportCard {
            VStack(spacing: 8 * scale) {
                Text("🎨").scaledFont(size: 56 * scale)
                    .accessibilityHidden(true)
                Text("Belum ada lukisan di hari ini")
                    .scaledFont(size: 28 * scale, weight: .medium)
                    .foregroundStyle(ReportColors.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28 * scale)
        }
    }
}
