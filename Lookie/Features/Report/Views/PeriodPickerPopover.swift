//
//  PeriodPickerPopover.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// What opens under the date button of the overall page: quick choices and a calendar to pick a first and a last day.
struct PeriodPickerPopover: View {
    @Environment(\.reportScale) private var scale
    let stage: ReportStage
    let close: () -> Void
    @State private var firstDay: Date?

    var body: some View {
        VStack(spacing: 8 * scale) {
            HStack(spacing: 8 * scale) {
                quick("1 hari", .day)
                quick("7 hari", .week)
                quick("1 bulan", .month)
                quick("Semua", .all)
            }
            .padding(.top, 20 * scale)
            Text(firstDay == nil ? "Pilih tanggal awal" : "Pilih tanggal akhir")
                .font(ReportFont.make(18 * scale))
                .foregroundStyle(ReportPalette.gray)
            RangeCalendar(calendar: stage.calendar, month: stage.range.end, marked: stage.markedDays(in:),
                          highlighted: firstDay.map { ReportRange(start: $0, end: $0, calendar: stage.calendar) } ?? stage.range) { day in
                pick(day)
            }
        }
    }

    private func quick(_ title: LocalizedStringKey, _ preset: ReportRange.Preset) -> some View {
        let chosen = stage.preset == preset
        return Button {
            close()
            Task { await stage.selectPreset(preset) }
        } label: {
            Text(title)
                .font(ReportFont.make(20 * scale))
                .foregroundStyle(chosen ? .white : ReportPalette.green)
                .padding(.horizontal, 18 * scale)
                .frame(minHeight: 48 * scale)
                .background(chosen ? ReportPalette.green : .clear, in: Capsule())
                .overlay(Capsule().stroke(ReportPalette.green, lineWidth: 1))
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func pick(_ day: Date) {
        guard let first = firstDay else {
            firstDay = day
            return
        }
        firstDay = nil
        close()
        Task { await stage.selectRange(start: first, end: day) }
    }
}
