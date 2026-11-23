//
//  RomChartCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Charts
import SwiftUI

// The highest arm lift over time as two lines, one for the left hand and one for the right hand.
struct RomChartCard: View {
    @Environment(\.reportScale) private var scale
    let points: [OverallReport.RomPoint]
    let oneDay: Bool
    @State private var touched: Date?
    @State private var showLeft = true
    @State private var showRight = true
    @State private var explaining = false

    private struct Entry: Identifiable {
        let at: Date
        let side: Side
        let run: Int
        let degrees: Double

        var id: String { "\(side)-\(run)-\(at.timeIntervalSince1970)" }
    }

    private var entries: [Entry] {
        allEntries.filter { $0.side == .left ? showLeft : showRight }
    }

    private var allEntries: [Entry] {
        Side.allCases.flatMap { side in
            OverallReport.romRuns(points, side: side).enumerated().flatMap { index, run in
                run.compactMap { point in
                    (side == .left ? point.left : point.right).map { Entry(at: point.at, side: side, run: index, degrees: $0) }
                }
            }
        }
    }

    private var note: String? {
        guard let best = RomInsight(degrees: OverallReport.bestRom(of: points)) else { return nil }
        let trends = Side.allCases.compactMap { side in
            RomTrendInsight(points: points, side: side).map { ReportInsightText.romTrend($0, side: side) }
        }
        let progress = trends.isEmpty ? ReportInsightText.romTrendTooShort : trends.joined(separator: " ")
        return ReportInsightText.rom(best) + "\n" + progress
    }

    private var chosenDay: Date? {
        guard let touched else { return nil }
        return entries.map(\.at).min { abs($0.timeIntervalSince(touched)) < abs($1.timeIntervalSince(touched)) }
    }

    private func color(_ side: Side) -> Color { side == .left ? ReportColors.blue : ReportColors.orange }

    var body: some View {
        ReportCard(padding: 36, radius: 32) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 20 * scale) {
                    Image(systemName: "chart.xyaxis.line")
                        .reportFont(size: 34 * scale, weight: .regular)
                        .foregroundStyle(ReportColors.blueText)
                        .accessibilityHidden(true)
                    Text("Grafik ROM")
                        .reportFont(size: 34 * scale, weight: .bold)
                        .accessibilityAddTraits(.isHeader)
                    Button { explaining = true } label: {
                        Image(systemName: "info.circle").reportFont(size: 25 * scale, weight: .regular)
                            .foregroundStyle(ReportColors.blueText)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apa itu ROM")
                    .popover(isPresented: $explaining) {
                        Text("Sudut tertinggi saat lengan diangkat ke samping")
                            .reportFont(size: 22 * scale)
                            .padding(20 * scale)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 420 * scale)
                    }
                }
                .foregroundStyle(ReportColors.ink)
                if let note { ReportInsightNote(text: note) }
                if allEntries.isEmpty {
                    Text("Belum ada data ROM di rentang ini")
                        .reportFont(size: 24 * scale, weight: .regular)
                        .foregroundStyle(ReportColors.gray)
                        .frame(maxWidth: .infinity, minHeight: 320 * scale)
                } else {
                    chart
                    HStack(spacing: 28 * scale) {
                        Spacer()
                        legend("Kiri", .left, isOn: $showLeft, other: showRight)
                        legend("Kanan", .right, isOn: $showRight, other: showLeft)
                    }
                }
                Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                    .reportFont(size: 20 * scale, weight: .regular)
                    .foregroundStyle(ReportColors.gray)
            }
        }
    }

    // A tick box for one arm's line; the last one left ticked cannot be switched off, so the chart never goes blank by accident.
    private func legend(_ title: LocalizedStringKey, _ side: Side, isOn: Binding<Bool>, other: Bool) -> some View {
        Button {
            guard !isOn.wrappedValue || other else { return }
            touched = nil
            withAnimation(.easeInOut(duration: 0.2)) { isOn.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 10 * scale) {
                Image(systemName: isOn.wrappedValue ? "checkmark.square.fill" : "square")
                    .reportFont(size: 28 * scale, weight: .regular)
                    .foregroundStyle(color(side))
                    .accessibilityHidden(true)
                Text(title).reportFont(size: 28 * scale, weight: .semibold).foregroundStyle(side == .left ? ReportColors.blueText : ReportColors.orangeText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .accessibilityAddTraits(isOn.wrappedValue ? .isSelected : [])
    }

    private var xTicks: [Date] {
        let days = Array(Set(allEntries.map(\.at))).sorted()
        return days.count <= 7 ? days : []
    }

    private var xDomain: ClosedRange<Date> {
        let dates = allEntries.map(\.at)
        guard let first = dates.min(), let last = dates.max() else { return Date()...Date() }
        guard first == last else { return first...last.addingTimeInterval(last.timeIntervalSince(first) * 0.05) }
        return first.addingTimeInterval(-43_200)...last.addingTimeInterval(43_200)
    }

    private var gridColor: Color { ReportColors.line }

    private var chart: some View {
        let ticks = RomAxis.ticks(for: (entries.isEmpty ? allEntries : entries).map(\.degrees))
        return Chart(entries) { entry in
            LineMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees), series: .value("Garis", "\(entry.side)-\(entry.run)"))
                .foregroundStyle(color(entry.side))
                .lineStyle(StrokeStyle(lineWidth: 2 * scale))
                .accessibilityHidden(true)
            PointMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees))
                .foregroundStyle(color(entry.side))
                .symbolSize(entry.at == chosenDay ? 180 * scale * scale : 90 * scale * scale)
                .accessibilityLabel(entry.at.formatted(oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.wide).year()))
                .accessibilityValue("\(entry.side == .left ? String(localized: "Kiri") : String(localized: "Kanan")) \(Int(entry.degrees.rounded()))°")
            if let day = chosenDay, entry.id == entries.first(where: { $0.at == day })?.id {
                RuleMark(x: .value("Waktu", day))
                    .foregroundStyle(ReportColors.gray.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1.5 * scale, dash: [4 * scale, 4 * scale]))
                    .annotation(position: .top, spacing: 6 * scale, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        info(for: day)
                    }
            }
        }
        .chartXSelection(value: $touched)
        .chartLegend(.hidden)
        .chartYScale(domain: (ticks.first ?? 0)...(ticks.last ?? 1))
        .chartXScale(domain: xDomain)
        .chartYAxis { yAxis(ticks) }
        .chartXAxis { xAxis }
        .frame(height: 380 * scale)
    }

    // The little box over the chosen day: the date, then the highest lift of each arm that day.
    private func info(for day: Date) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            Text(day, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated).year())
                .reportFont(size: 22 * scale, weight: .semibold)
                .foregroundStyle(ReportColors.ink)
            ForEach(Side.allCases, id: \.self) { side in
                if let degrees = entries.first(where: { $0.side == side && $0.at == day })?.degrees {
                    HStack(spacing: 8 * scale) {
                        Circle().fill(color(side)).frame(width: 14 * scale, height: 14 * scale)
                        Text(side == .left ? "Kiri" : "Kanan")
                            .reportFont(size: 22 * scale, weight: .regular)
                        Text("\(Int(degrees.rounded()))°")
                            .reportFont(size: 22 * scale, weight: .semibold)
                    }
                    .foregroundStyle(side == .left ? ReportColors.blueText : ReportColors.orangeText)
                }
            }
        }
        .padding(12 * scale)
        .background(.white, in: RoundedRectangle(cornerRadius: 12 * scale, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12 * scale, style: .continuous).stroke(ReportColors.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 4 * scale, y: 2 * scale)
        .accessibilityElement(children: .combine)
    }

    @AxisContentBuilder private func yAxis(_ ticks: [Double]) -> some AxisContent {
        AxisMarks(position: .leading, values: ticks) { value in
            AxisGridLine().foregroundStyle(gridColor)
            AxisValueLabel {
                if let degrees = value.as(Double.self) {
                    Text("\(Int(degrees))°").reportFont(size: 22 * scale, weight: .regular).foregroundStyle(ReportColors.gray)
                }
            }
        }
    }

    @AxisContentBuilder private var xAxis: some AxisContent {
        if xTicks.isEmpty {
            AxisMarks(values: .automatic(desiredCount: 6), content: xMark)
        } else {
            AxisMarks(values: xTicks, content: xMark)
        }
    }

    @AxisMarkBuilder private func xMark(_ value: AxisValue) -> some AxisMark {
        AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
            if let date = value.as(Date.self) {
                Text(date, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated))
                    .reportFont(size: 22 * scale, weight: .regular).foregroundStyle(ReportColors.gray)
            }
        }
    }
}
