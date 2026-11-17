//
//  RomChartCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Charts
import SwiftUI

// The highest arm lift over time as one line, for the right hand or the left hand.
struct RomChartCard: View {
    @Environment(\.reportScale) private var scale
    let points: [OverallReport.RomPoint]
    let oneDay: Bool
    @State private var side: Side = .right

    private struct Entry: Identifiable {
        let at: Date
        let run: Int
        let degrees: Double

        var id: String { "\(run)-\(at.timeIntervalSince1970)" }
    }

    private var entries: [Entry] {
        OverallReport.romRuns(points, side: side).enumerated().flatMap { index, run in
            run.compactMap { point in
                (side == .left ? point.left : point.right).map { Entry(at: point.at, run: index, degrees: $0) }
            }
        }
    }

    private var note: String? {
        RomTrendInsight(points: points, side: side).map { ReportInsightText.romTrend($0, side: side) }
    }

    private var lineColor: Color { side == .left ? ReportPalette.leftHand : ReportPalette.rightHand }

    var body: some View {
        ReportCard(padding: 32) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 16 * scale) {
                    Image(decorative: "reportChart").resizable().scaledToFit().frame(width: 32 * scale, height: 32 * scale)
                    ReportHeading(title: "Perkembangan ROM")
                        .foregroundStyle(ReportPalette.green)
                    Spacer()
                    RomSideToggle(side: $side)
                }
                if entries.isEmpty {
                    Text("Belum ada data ROM di rentang ini")
                        .font(ReportFont.make(22 * scale))
                        .foregroundStyle(ReportPalette.gray)
                        .frame(maxWidth: .infinity, minHeight: 320 * scale)
                } else {
                    chart
                }
                if let note { ReportInsightNote(text: note) }
                Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                    .font(ReportFont.make(16 * scale))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
    }

    // One tick under every painted day, or six evenly spaced ones when there are many.
    private var xTicks: [Date] {
        let days = Array(Set(entries.map(\.at))).sorted()
        return days.count <= 7 ? days : []
    }

    // The chart runs a little past the last day, so that its label fits under it.
    private var xDomain: ClosedRange<Date> {
        let dates = entries.map(\.at)
        guard let first = dates.min(), let last = dates.max() else { return Date()...Date() }
        guard first == last else { return first...last.addingTimeInterval(last.timeIntervalSince(first) * 0.05) }
        return first.addingTimeInterval(-43_200)...last.addingTimeInterval(43_200)
    }

    private var gridColor: Color { ReportPalette.gray.opacity(0.45) }

    private var chart: some View {
        let ticks = RomAxis.ticks(for: entries.map(\.degrees))
        return Chart(entries) { entry in
            LineMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees), series: .value("Garis", entry.run))
                .foregroundStyle(lineColor)
                .lineStyle(StrokeStyle(lineWidth: 1.5 * scale))
            PointMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees))
                .foregroundStyle(lineColor)
                .symbolSize(100 * scale * scale)
        }
        .chartYScale(domain: (ticks.first ?? 0)...(ticks.last ?? 1))
        .chartXScale(domain: xDomain)
        .chartPlotStyle { plot in plot.overlay(Rectangle().stroke(gridColor, lineWidth: 1)) }
        .chartYAxis { yAxis(ticks) }
        .chartXAxis { xAxis }
        .frame(height: 380 * scale)
    }

    @AxisContentBuilder private func yAxis(_ ticks: [Double]) -> some AxisContent {
        AxisMarks(position: .leading, values: ticks) { value in
            AxisGridLine().foregroundStyle(gridColor)
            AxisValueLabel {
                if let degrees = value.as(Double.self) {
                    Text("\(Int(degrees))°").font(ReportFont.make(22 * scale)).foregroundStyle(ReportPalette.green)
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
        AxisGridLine().foregroundStyle(gridColor)
        AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
            if let date = value.as(Date.self) {
                Text(date, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated))
                    .font(ReportFont.make(22 * scale)).foregroundStyle(ReportPalette.green)
            }
        }
    }
}
