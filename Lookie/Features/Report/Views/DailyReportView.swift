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

    var body: some View {
        ScrollView {
            VStack(spacing: 40 * scale) {
                topRow
                if !stage.isDayReady {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(.top, 80 * scale)
                } else if stage.dayPaintings.isEmpty {
                    emptyDay
                } else {
                    PaintingPickerStrip(stage: stage, router: router)
                    if stage.selectedSession == nil {
                        Text("Belum ada data gerakan. Lukisan ini dibuat dengan sentuhan.")
                            .font(ReportFont.make(22 * scale))
                            .foregroundStyle(ReportPalette.gray)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack(spacing: 24 * scale) {
                        PlayTimeCard(seconds: stage.selectedSession?.stats.duration)
                            .frame(width: 572 * scale)
                        HandDominanceCard(dominance: stage.selectedSession?.dominance ?? [:])
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 24 * scale) {
                        RomCard(degrees: stage.selectedSession?.stats.romDegrees ?? [:])
                            .frame(width: 665 * scale)
                        HeatmapCard(session: stage.selectedSession)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    ReportPDFButton(choices: pdfChoices)
                }
            }
            .padding(.horizontal, ReportScrollFade.sideRoom * scale)
            .padding(.top, ReportScrollFade.height * scale)
            .padding(.bottom, 40 * scale)
        }
        .scrollIndicators(.hidden)
        .reportScrollFade()
    }

    private var topRow: some View {
        HStack {
            ReportHeading(title: "Detail harian")
                .foregroundStyle(.black)
            Spacer()
            ReportDateButton(title: dateTitle) { choosingDay = true }
                .popover(isPresented: $choosingDay) {
                    RangeCalendar(calendar: stage.calendar, month: stage.day, marked: stage.markedDays(in:),
                                  highlighted: ReportRange(start: stage.day, end: stage.day, calendar: stage.calendar)) { day in
                        choosingDay = false
                        Task { await stage.selectDay(day) }
                    }
                }
        }
    }

    // Saving asks which report: the chosen painting's, when one is chosen, or the whole day's.
    private var pdfChoices: [ReportPDFChoice] {
        var choices: [ReportPDFChoice] = []
        if let painting = stage.dayPaintings.first(where: { $0.id == stage.selectedPaintingID }) {
            choices.append(ReportPDFChoice(title: "Laporan lukisan ini") { await paintingPDF(painting) })
        }
        choices.append(ReportPDFChoice(title: "Laporan harian") { dailyPDF() })
        return choices
    }

    private func paintingPDF(_ painting: Painting) async -> URL? {
        let image = await stage.printImage(for: painting.id)
        return ReportPDFMaker.painting(painting, image: image, session: stage.selectedSession, calendar: stage.calendar)
    }

    private func dailyPDF() -> URL? {
        ReportPDFMaker.daily(day: stage.day, entries: stage.dayEntries, calendar: stage.calendar)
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
                    .font(ReportFont.make(28 * scale))
                    .foregroundStyle(.black)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28 * scale)
        }
    }
}
