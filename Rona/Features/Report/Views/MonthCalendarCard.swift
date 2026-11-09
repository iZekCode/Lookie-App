//
//  MonthCalendarCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// One month: a dot under days with paintings, a star when that day's quest was painted.
struct MonthCalendarCard: View {
    let stage: ReportStage

    var body: some View {
        let grid = MonthGrid(month: stage.month, calendar: stage.calendar)
        let marked = stage.markedDays
        let quests = stage.questDays
        ReportCard {
            VStack(spacing: 16) {
                HStack {
                    RoundIconButton(symbol: "chevron.left", label: "Bulan sebelumnya", tint: Theme.report) {
                        withAnimation(.easeInOut(duration: 0.2)) { stage.shiftMonth(by: -1) }
                    }
                    Spacer()
                    Text(stage.month.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "id_ID"))))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    RoundIconButton(symbol: "chevron.right", label: "Bulan berikutnya", tint: Theme.report) {
                        withAnimation(.easeInOut(duration: 0.2)) { stage.shiftMonth(by: 1) }
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                    ForEach(grid.weekdays, id: \.self) { name in
                        Text(name)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(Array(grid.cells.enumerated()), id: \.offset) { _, day in
                        if let day {
                            DayCell(day: day,
                                    isToday: stage.calendar.isDateInToday(day),
                                    isSelected: stage.calendar.isDate(day, inSameDayAs: stage.selected),
                                    hasPaintings: marked.contains(day),
                                    questDone: quests.contains(day)) {
                                stage.select(day)
                            }
                        } else {
                            Color.clear.frame(height: 56)
                        }
                    }
                }
            }
        }
    }
}

private struct DayCell: View {
    let day: Date
    let isToday: Bool
    let isSelected: Bool
    let hasPaintings: Bool
    let questDone: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            VStack(spacing: 2) {
                Text(day.formatted(.dateTime.day()))
                    .font(.system(size: 20, weight: isSelected ? .black : .bold, design: .rounded))
                    .foregroundStyle(isSelected ? .white : Theme.ink)
                HStack(spacing: 3) {
                    Circle()
                        .fill(hasPaintings ? (isSelected ? .white : Theme.paint) : .clear)
                        .frame(width: 7, height: 7)
                    if questDone {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(isSelected ? .white : .orange)
                    }
                }
                .frame(height: 10)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                Circle()
                    .fill(isSelected ? AnyShapeStyle(Theme.report.gradient) : AnyShapeStyle(Color.clear))
                    .overlay(Circle().stroke(isToday ? Theme.paint : .clear, lineWidth: 3))
                    .frame(width: 56, height: 56)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "id_ID"))))
        .accessibilityValue(hasPaintings ? "Ada lukisan" : "Tidak ada lukisan")
    }
}
