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

    var body: some View {
        ScrollView {
            VStack(spacing: 40 * scale) {
                topRow
                if let overall = stage.overall, stage.isRangeReady {
                    if overall.sessionCount == 0 {
                        emptyRange
                    } else {
                        cards(overall)
                        HandDominanceCard(dominance: overall.dominance)
                        RomChartCard(points: overall.romSeries, oneDay: overall.range.dayCount(calendar: stage.calendar) == 1)
                        ReportPDFButton(choices: [ReportPDFChoice(title: "Laporan keseluruhan") {
                            ReportPDFMaker.overall(overall, preset: stage.preset, calendar: stage.calendar, today: stage.today)
                        }])
                    }
                } else {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity).padding(.top, 80 * scale)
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
            ReportHeading(title: "Detail keseluruhan")
                .foregroundStyle(.black)
            Spacer()
            ReportDateButton(title: periodTitle) { choosingPeriod = true }
                .popover(isPresented: $choosingPeriod) {
                    PeriodPickerPopover(stage: stage) { choosingPeriod = false }
                }
        }
    }

    private func cards(_ overall: OverallReport) -> some View {
        HStack(spacing: 26 * scale) {
            ForEach(OverallReportWords(overall: overall, calendar: stage.calendar, today: stage.today).items) { item in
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
                Text("🎨").scaledFont(size: 56 * scale).accessibilityHidden(true)
                Text("Belum ada lukisan di rentang ini")
                    .font(ReportFont.make(28 * scale))
                    .foregroundStyle(.black)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28 * scale)
        }
    }
}
