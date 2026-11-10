//
//  RomChartCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Charts
import SwiftUI

// The highest arm lift over time, one line for each hand.
struct RomChartCard: View {
    @Environment(\.reportScale) private var scale
    let points: [OverallReport.RomPoint]
    let oneDay: Bool

    private struct Entry: Identifiable {
        let id = UUID()
        let at: Date
        let side: Side
        let degrees: Double
    }

    private var entries: [Entry] {
        points.flatMap { point -> [Entry] in
            var list: [Entry] = []
            if let left = point.left { list.append(Entry(at: point.at, side: .left, degrees: left)) }
            if let right = point.right { list.append(Entry(at: point.at, side: .right, degrees: right)) }
            return list
        }
    }

    var body: some View {
        ReportCard(padding: 32) {
            VStack(alignment: .leading, spacing: 24 * scale) {
                HStack(spacing: 16 * scale) {
                    Image("reportChart").resizable().scaledToFit().frame(width: 32 * scale, height: 32 * scale)
                    Text("Grafik ROM")
                        .font(ReportFont.make(34 * scale, .bold))
                        .foregroundStyle(ReportPalette.green)
                }
                if entries.isEmpty {
                    Text("Belum ada data ROM di rentang ini")
                        .font(ReportFont.make(22 * scale, .medium))
                        .foregroundStyle(ReportPalette.gray)
                        .frame(maxWidth: .infinity, minHeight: 320 * scale)
                } else {
                    chart
                    legend
                }
                Text("*Pengukuran berdasarkan perkiraan kamera, bukan pengukuran klinis")
                    .font(ReportFont.make(16 * scale, .bold))
                    .foregroundStyle(ReportPalette.gray)
            }
        }
    }

    private var chart: some View {
        Chart(entries) { entry in
            LineMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees), series: .value("Tangan", entry.side.rawValue))
                .foregroundStyle(by: .value("Tangan", entry.side.rawValue))
                .lineStyle(StrokeStyle(lineWidth: 2 * scale))
            PointMark(x: .value("Waktu", entry.at), y: .value("Derajat", entry.degrees))
                .foregroundStyle(by: .value("Tangan", entry.side.rawValue))
                .symbolSize(70 * scale * scale)
        }
        .chartForegroundStyleScale([Side.left.rawValue: ReportPalette.leftHand, Side.right.rawValue: ReportPalette.rightHand])
        .chartLegend(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine().foregroundStyle(ReportPalette.border)
                AxisValueLabel {
                    if let degrees = value.as(Double.self) {
                        Text("\(Int(degrees))°").font(ReportFont.make(22 * scale)).foregroundStyle(ReportPalette.green)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                AxisGridLine().foregroundStyle(ReportPalette.border)
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: oneDay ? .dateTime.hour().minute() : .dateTime.day().month(.abbreviated))
                            .font(ReportFont.make(22 * scale)).foregroundStyle(ReportPalette.green)
                    }
                }
            }
        }
        .frame(height: 360 * scale)
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 16 * scale) {
            key("Tangan kanan", ReportPalette.rightHand)
            key("Tangan kiri", ReportPalette.leftHand)
        }
    }

    private func key(_ title: LocalizedStringKey, _ color: Color) -> some View {
        HStack(spacing: 16 * scale) {
            Circle().fill(color).frame(width: 34 * scale, height: 34 * scale)
            Text(title).font(ReportFont.make(22 * scale, .bold)).foregroundStyle(color)
        }
    }
}
