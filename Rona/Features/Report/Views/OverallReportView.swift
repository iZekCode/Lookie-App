//
//  OverallReportView.swift
//  Rona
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
        let days = overall.range.dayCount(calendar: stage.calendar)
        let reviewed = String(localized: "Ditinjau dalam \(days) hari terakhir")
        return HStack(spacing: 26 * scale) {
            StatCard(icon: "reportController32", title: "Total aktivitas",
                     value: [.init(text: "\(overall.sessionCount)"), .init(text: String(localized: "Sesi"), isUnit: true)],
                     note: percent(overall.sessionChange), trend: trend(overall.sessionChange), caption: reviewed)
            StatCard(icon: "reportCalendarCard", title: "Hari aktif",
                     value: [.init(text: "\(overall.activeDays)"), .init(text: String(localized: "Hari"), isUnit: true)],
                     note: overall.streak >= 2 ? String(localized: "\(overall.streak) kali berturut-turut") : nil,
                     caption: overall.streakStart.map { String(localized: "Dari tanggal \(dayName($0))") } ?? reviewed)
            StatCard(icon: "reportClock", title: "Total durasi", value: duration(overall.totalDuration),
                     note: percent(overall.durationChange), trend: trend(overall.durationChange), caption: reviewed)
            StatCard(icon: "reportEye", title: "Aktivitas terakhir", value: [.init(text: lastActivity(overall))], caption: reviewed)
        }
    }

    // MARK: Words

    private func percent(_ change: Double?) -> String? {
        guard let change, abs(change) >= 0.005 else { return nil }
        let number = Int((abs(change) * 100).rounded())
        return change > 0 ? String(localized: "\(number)% kenaikan") : String(localized: "\(number)% penurunan")
    }

    private func trend(_ change: Double?) -> StatCard.Trend {
        guard let change, abs(change) >= 0.005 else { return .none }
        return change > 0 ? .up : .down
    }

    private func duration(_ seconds: TimeInterval) -> [StatCard.Part] {
        let minutes = Int((seconds / 60).rounded())
        let minuteUnit = String(localized: "Menit").lowercased()
        guard minutes >= 60 else { return [.init(text: "\(minutes)"), .init(text: minuteUnit, isUnit: true)] }
        return [.init(text: "\(minutes / 60)"), .init(text: String(localized: "jam"), isUnit: true),
                .init(text: "\(minutes % 60)"), .init(text: minuteUnit, isUnit: true)]
    }

    private func lastActivity(_ overall: OverallReport) -> String {
        switch overall.daysSinceLastActivity(today: stage.today, calendar: stage.calendar) {
        case nil: "—"
        case 0?: String(localized: "Hari ini")
        case 1?: String(localized: "Kemarin")
        case let days?: String(localized: "\(days) hari lalu")
        }
    }

    private func dayName(_ day: Date) -> String {
        day.formatted(Date.FormatStyle(locale: .current, calendar: stage.calendar, timeZone: stage.calendar.timeZone).day().month(.wide))
    }

    private var periodTitle: String {
        if stage.preset == .all { return String(localized: "Semua waktu") }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.calendar = stage.calendar
        formatter.timeZone = stage.calendar.timeZone
        formatter.dateFormat = "d MMM, yyyy"
        let range = stage.range
        if range.start == range.end { return formatter.string(from: range.start) }
        return "\(formatter.string(from: range.start)) - \(formatter.string(from: range.end))"
    }

    private var emptyRange: some View {
        ReportCard {
            VStack(spacing: 8 * scale) {
                Text("🎨").font(.system(size: 56 * scale))
                Text("Belum ada lukisan di rentang ini")
                    .font(ReportFont.make(28 * scale))
                    .foregroundStyle(.black)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28 * scale)
        }
    }
}
