//
//  OverallReportWords.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation
import SwiftUI

// One number block of the overall page, with its words ready; the screen and the PDF both draw it.
struct OverallStatItem: Identifiable {
    let icon: String
    let title: LocalizedStringKey
    let value: [StatCard.Part]
    var note: String?
    var trend: StatCard.Trend = .none
    let caption: String

    var id: String { icon }
}

// The words of the overall page: its four number blocks and the name of the period, so the screen and the PDF say the same thing.
struct OverallReportWords {
    let overall: OverallReport
    let calendar: Calendar
    let today: Date

    var items: [OverallStatItem] {
        let days = overall.range.dayCount(calendar: calendar)
        let reviewed = String(localized: "Ditinjau dalam \(days) hari terakhir")
        return [
            OverallStatItem(icon: "reportController32", title: "Total Aktivitas",
                            value: [.init(text: "\(overall.sessionCount)"), .init(text: String(localized: "Sesi"), isUnit: true)],
                            note: percent(overall.sessionChange), trend: trend(overall.sessionChange), caption: reviewed),
            OverallStatItem(icon: "reportCalendarCard", title: "Hari Aktif",
                            value: [.init(text: "\(overall.activeDays)"), .init(text: String(localized: "Hari"), isUnit: true)],
                            note: overall.streak >= 2 ? String(localized: "\(overall.streak) kali berturut-turut") : nil,
                            caption: overall.streakStart.map { String(localized: "Dari tanggal \(dayName($0))") } ?? reviewed),
            OverallStatItem(icon: "reportClock", title: "Total Durasi", value: duration(overall.totalDuration),
                            note: percent(overall.durationChange), trend: trend(overall.durationChange), caption: reviewed),
            OverallStatItem(icon: "reportEye", title: "Aktivitas terakhir", value: [.init(text: lastActivity)], caption: reviewed),
        ]
    }

    // The range as the date button shows it: "Semua waktu", one day, or first day to last day.
    static func periodTitle(range: ReportRange, preset: ReportRange.Preset?, calendar: Calendar) -> String {
        if preset == .all { return String(localized: "Semua waktu") }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "d MMM, yyyy"
        if range.start == range.end { return formatter.string(from: range.start) }
        return "\(formatter.string(from: range.start)) - \(formatter.string(from: range.end))"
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

    private var lastActivity: String {
        switch overall.daysSinceLastActivity(today: today, calendar: calendar) {
        case nil: "—"
        case 0?: String(localized: "Hari ini")
        case 1?: String(localized: "Kemarin")
        case let days?: String(localized: "\(days) hari lalu")
        }
    }

    private func dayName(_ day: Date) -> String {
        day.formatted(Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone).day().month(.wide))
    }
}
