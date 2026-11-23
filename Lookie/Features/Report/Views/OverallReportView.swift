//
//  OverallReportView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The "Aktivitas keseluruhan" page: the numbers of a whole date range.
struct OverallReportView: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    @State private var choosingPeriod = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32 * scale) {
                topRow
                if let overall = stage.overall, stage.isRangeReady {
                    if overall.sessionCount == 0 {
                        emptyRange
                    } else {
                        if typeSize >= .xxLarge {
                            VStack(spacing: 28 * scale) {
                                DominanceDonutCard(dominance: overall.dominance)
                                cards(overall)
                            }
                        } else {
                            HStack(alignment: .top, spacing: 28 * scale) {
                                DominanceDonutCard(dominance: overall.dominance)
                                cards(overall)
                                    .frame(width: 545 * scale)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                        RomChartCard(points: overall.romSeries, oneDay: overall.range.dayCount(calendar: stage.calendar) == 1)
                        ReportFootnote()
                    }
                } else {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(.top, 80 * scale)
                }
            }
            .padding(.horizontal, ReportScrollFade.sideRoom * scale)
            .padding(.top, ReportScrollFade.height * scale)
            .padding(.bottom, 64 * scale)
        }
        .scrollIndicators(.hidden)
        .reportScrollFade()
    }

    private var topRow: some View {
        ReportTopRow(title: "Hasil Aktivitas") {
            ReportDateButton(title: periodTitle) { choosingPeriod = true }
                .popover(isPresented: $choosingPeriod) {
                    PeriodPickerPopover(stage: stage) { choosingPeriod = false }
                }
            if let overall = stage.overall, stage.isRangeReady, overall.sessionCount > 0 {
                ReportPDFButton(choices: [ReportPDFChoice(title: "Laporan keseluruhan") {
                    ReportPDFMaker.overall(overall, preset: stage.preset, calendar: stage.calendar, today: stage.today)
                }])
            }
        }
    }

    private func cards(_ overall: OverallReport) -> some View {
        VStack(spacing: 24 * scale) {
            ForEach(OverallReportWords(overall: overall, calendar: stage.calendar, today: stage.today).items.prefix(3)) { item in
                StatCard(icon: item.icon, title: item.title, value: item.value, note: item.note, trend: item.trend, caption: item.caption)
            }
        }
    }

    private var periodTitle: String {
        OverallReportWords.periodTitle(range: stage.range, preset: stage.preset, calendar: stage.calendar)
    }

    private var emptyRange: some View {
        ReportCard {
            VStack(spacing: 8 * scale) {
                Text("🎨").reportFont(size: 56 * scale).accessibilityHidden(true)
                Text("Belum ada lukisan di rentang ini")
                    .reportFont(size: 28 * scale, weight: .medium)
                    .foregroundStyle(ReportColors.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28 * scale)
        }
    }
}
