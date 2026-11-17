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
            VStack(alignment: .leading, spacing: 28 * scale) {
                topRow
                if !stage.isDayReady {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(.top, 80 * scale)
                } else if stage.dayPaintings.isEmpty {
                    emptyDay
                } else {
                    PaintingPickerStrip(stage: stage, router: router)
                    if stage.selectedSession == nil {
                        Text("Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                            .scaledFont(size: 26 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.gray)
                    }
                    sectionTitle("Detail")
                    HandDominanceCard(dominance: stage.selectedSession?.dominance ?? [:])
                    details
                }
            }
            .padding(.horizontal, ReportScrollFade.sideRoom * scale)
            .padding(.top, ReportScrollFade.height * scale)
            .padding(.bottom, 40 * scale)
        }
        .scrollIndicators(.hidden)
        .reportScrollFade()
    }

    // Side by side at the normal size; under each other once Larger Text makes the columns too narrow.
    @ViewBuilder private var details: some View {
        let heatmap = HeatmapCard(session: stage.selectedSession)
        let playTime = PlayTimeCard(seconds: stage.selectedSession?.stats.duration)
        let rom = RomCard(degrees: stage.selectedSession?.stats.romDegrees ?? [:])
        if typeSize >= .xxLarge {
            VStack(spacing: 24 * scale) {
                playTime
                heatmap
                rom
            }
        } else {
            HStack(alignment: .top, spacing: 34 * scale) {
                heatmap
                VStack(spacing: 24 * scale) {
                    playTime
                    rom
                }
                .frame(width: 556 * scale)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .scaledFont(size: 36 * scale, weight: .semibold)
            .foregroundStyle(ReportColors.ink)
            .accessibilityAddTraits(.isHeader)
    }

    // The title and the two buttons in one row; when Larger Text leaves no room, the buttons drop under the title.
    private var topRow: some View {
        let dateButton = ReportDateButton(title: dateTitle) { choosingDay = true }
            .popover(isPresented: $choosingDay) {
                RangeCalendar(calendar: stage.calendar, month: stage.day, marked: stage.markedDays(in:),
                              highlighted: ReportRange(start: stage.day, end: stage.day, calendar: stage.calendar)) { day in
                    choosingDay = false
                    Task { await stage.selectDay(day) }
                }
            }
        return ReportTopRow(title: "Hasil kegiatan") {
            dateButton
            if !stage.dayPaintings.isEmpty {
                ReportPDFButton(choices: pdfChoices, picker: pdfPicker)
            }
        }
    }

    // Saving asks which report: the chosen painting's, or a list of the day's paintings to tick.
    private var pdfChoices: [ReportPDFChoice] {
        guard let painting = stage.dayPaintings.first(where: { $0.id == stage.selectedPaintingID }) else { return [] }
        return [ReportPDFChoice(title: "Laporan lukisan ini") { await paintingPDF(painting) }]
    }

    private var pdfPicker: ReportPDFPicker {
        ReportPDFPicker(paintings: stage.dayPaintings, calendar: stage.calendar, thumbnail: { await stage.thumbnail(for: $0) }) { ids in
            // Several pictures share one page, so each needs fewer pixels than a page of its own.
            await ReportPDFMaker.paintings(stage.pdfItems(for: ids), image: { await stage.printImage(for: $0, maxPixels: ids.count == 1 ? 2000 : 1000) },
                                           day: stage.day, calendar: stage.calendar)
        }
    }

    private func paintingPDF(_ painting: Painting) async -> URL? {
        let image = await stage.printImage(for: painting.id)
        return ReportPDFMaker.painting(painting, image: image, session: stage.selectedSession, calendar: stage.calendar)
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
