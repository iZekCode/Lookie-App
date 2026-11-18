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
    @ScaledMetric(relativeTo: .body) private var growth = 1.0

    var body: some View {
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var content: some View {
        VStack(spacing: 8 * scale) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8 * scale), count: growth > 1.15 ? 2 : 4), spacing: 8 * scale) {
                chips(0..<4)
            }
            .frame(width: RangeCalendar.width(scale: scale, growth: growth) - 40 * scale)
            .padding(.top, 20 * scale)
            Text(firstDay == nil ? "Pilih tanggal awal" : "Pilih tanggal akhir")
                .scaledFont(size: 18 * scale, weight: .regular)
                .foregroundStyle(ReportColors.gray)
            RangeCalendar(calendar: stage.calendar, month: stage.range.end, marked: stage.markedDays(in:),
                          highlighted: firstDay.map { ReportRange(start: $0, end: $0, calendar: stage.calendar) } ?? stage.range) { day in
                pick(day)
            }
        }
    }

    private static let presets: [(title: LocalizedStringKey, preset: ReportRange.Preset)] = [
        ("1 hari", .day), ("7 hari", .week), ("1 bulan", .month), ("Semua", .all),
    ]

    private func chips(_ range: Range<Int>) -> some View {
        ForEach(range, id: \.self) { index in
            quick(Self.presets[index].title, Self.presets[index].preset)
        }
    }

    private func quick(_ title: LocalizedStringKey, _ preset: ReportRange.Preset) -> some View {
        let chosen = stage.preset == preset
        return Button {
            firstDay = nil
            Task { await stage.selectPreset(preset) }
        } label: {
            Text(title)
                .scaledFont(size: 20 * scale, weight: .medium)
                .foregroundStyle(ReportColors.blueText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12 * scale)
                .frame(maxWidth: .infinity, minHeight: 48 * scale)
                .background(chosen ? ReportColors.blueButton : .clear, in: Capsule())
                .overlay(Capsule().stroke(ReportColors.blueEdge, lineWidth: 1))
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
