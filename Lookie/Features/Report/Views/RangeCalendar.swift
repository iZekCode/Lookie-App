//
//  RangeCalendar.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A month calendar to pick days: the days with paintings get a dot, and the chosen days are painted green.
struct RangeCalendar: View {
    @Environment(\.reportScale) private var scale
    let calendar: Calendar
    let marked: (Date) -> Set<Date>
    let highlighted: ReportRange?
    let onPick: (Date) -> Void
    @State private var month: Date

    init(calendar: Calendar, month: Date, marked: @escaping (Date) -> Set<Date>, highlighted: ReportRange?,
         onPick: @escaping (Date) -> Void) {
        self.calendar = calendar
        self.marked = marked
        self.highlighted = highlighted
        self.onPick = onPick
        _month = State(initialValue: month)
    }

    var body: some View {
        let grid = MonthGrid(month: month, calendar: calendar)
        let dots = marked(month)
        VStack(spacing: 12 * scale) {
            header
            HStack(spacing: 0) {
                ForEach(grid.weekdays, id: \.self) { name in
                    Text(name)
                        .font(ReportFont.make(18 * scale))
                        .foregroundStyle(ReportPalette.gray)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 6 * scale) {
                ForEach(Array(grid.cells.enumerated()), id: \.offset) { _, day in
                    if let day { cell(day, hasPainting: dots.contains(day)) } else { Color.clear.frame(height: 56 * scale) }
                }
            }
        }
        .padding(20 * scale)
        .frame(width: 520 * scale)
    }

    private var header: some View {
        HStack {
            arrow("chevron.left", by: -1, label: "Bulan sebelumnya")
            Spacer()
            Text(month, format: Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone)
                .month(.wide).year())
                .font(ReportFont.make(26 * scale))
                .foregroundStyle(.black)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            arrow("chevron.right", by: 1, label: "Bulan berikutnya")
        }
    }

    private func arrow(_ symbol: String, by months: Int, label: LocalizedStringKey) -> some View {
        Button {
            month = calendar.date(byAdding: .month, value: months, to: month) ?? month
        } label: {
            Image(systemName: symbol)
                .scaledFont(size: 22 * scale, weight: .bold)
                .foregroundStyle(ReportPalette.green)
                .frame(width: 56 * scale, height: 56 * scale)
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }

    private func cell(_ day: Date, hasPainting: Bool) -> some View {
        let edge = highlighted.map { $0.start == day || $0.end == day } ?? false
        let inside = highlighted.map { $0.contains(day, calendar: calendar) } ?? false
        return Button {
            onPick(day)
        } label: {
            VStack(spacing: 2 * scale) {
                Text("\(calendar.component(.day, from: day))")
                    .font(ReportFont.make(22 * scale))
                    .foregroundStyle(edge ? .white : .black)
                Circle()
                    .fill(hasPainting ? (edge ? .white : ReportPalette.green) : .clear)
                    .frame(width: 7 * scale, height: 7 * scale)
            }
            .frame(maxWidth: .infinity, minHeight: 56 * scale)
            .background(edge ? ReportPalette.green : (inside ? ReportPalette.chosen : .clear),
                        in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(day, format: Date.FormatStyle(locale: .current, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.wide).day().month(.wide)))
        .accessibilityValue(hasPainting ? "Ada lukisan" : "")
        .accessibilityAddTraits(edge || inside ? .isSelected : [])
    }
}
